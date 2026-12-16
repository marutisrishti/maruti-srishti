import { createHash, randomBytes } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();
const db = getFirestore();
const REGION = "asia-south1";

async function requireAdmin(uid: string): Promise<void> {
  const snap = await db.collection("users").doc(uid).get();
  const profile = snap.data();
  if (!snap.exists || profile?.active !== true || profile?.role !== "admin") {
    throw new HttpsError("permission-denied", "Only an active society administrator can perform this action.");
  }
}

function normaliseFlatId(value: unknown): string {
  if (typeof value !== "string") throw new HttpsError("invalid-argument", "A valid flat number is required.");
  const flatId = value.trim().toUpperCase();
  if (!/^[A-Z0-9-]{1,20}$/.test(flatId)) throw new HttpsError("invalid-argument", "Flat number format is invalid.");
  return flatId;
}

function hashCode(code: string): string {
  return createHash("sha256").update(code).digest("hex");
}

export const createResidentInvitation = onCall({ region: REGION, enforceAppCheck: true }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  await requireAdmin(request.auth.uid);
  const flatId = normaliseFlatId(request.data?.flatId);
  const memberRef = db.collection("members").doc(flatId);
  const memberSnap = await memberRef.get();
  if (!memberSnap.exists || memberSnap.data()?.active !== true) throw new HttpsError("not-found", "This flat does not exist or is inactive.");

  const existing = await db.collection("users").where("flatId", "==", flatId)
    .where("role", "==", "resident").where("active", "==", true).limit(1).get();
  if (!existing.empty) throw new HttpsError("failed-precondition", "This flat already has an active resident account. Release the previous account first.");

  const code = randomBytes(18).toString("base64url").toUpperCase();
  await db.collection("residentInvitations").doc(hashCode(code)).set({
    flatId, createdBy: request.auth.uid, createdAt: FieldValue.serverTimestamp(),
    expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    usedAt: null, usedBy: null, revoked: false
  });
  await db.collection("auditLogs").add({
    action: "resident_invitation_created", flatId, actorUid: request.auth.uid,
    createdAt: FieldValue.serverTimestamp()
  });
  return { code, flatId, expiresInDays: 7, message: "Show this code to the intended resident. It will not be displayed again." };
});

export const activateVerifiedResident = onCall({ region: REGION, enforceAppCheck: true }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Create an account and sign in first.");
  if (request.auth.token.email_verified !== true) throw new HttpsError("failed-precondition", "Verify your email address before activating your resident account.");
  const uid = request.auth.uid;
  const email = request.auth.token.email;
  if (typeof email !== "string" || !email) throw new HttpsError("failed-precondition", "A verified email address is required.");

  const name = typeof request.data?.name === "string" ? request.data.name.trim() : "";
  const code = typeof request.data?.invitationCode === "string" ? request.data.invitationCode.trim().toUpperCase() : "";
  if (name.length < 2 || name.length > 80 || !/^[A-Z0-9_-]{20,40}$/.test(code)) {
    throw new HttpsError("invalid-argument", "Enter your name and a valid invitation code.");
  }

  const inviteRef = db.collection("residentInvitations").doc(hashCode(code));
  const userRef = db.collection("users").doc(uid);
  const flatId = await db.runTransaction(async (tx) => {
    const inviteSnap = await tx.get(inviteRef);
    const userSnap = await tx.get(userRef);
    if (userSnap.exists) throw new HttpsError("already-exists", "An account profile already exists. Contact the society administrator.");
    if (!inviteSnap.exists) throw new HttpsError("not-found", "Invitation code is invalid or expired.");
    const invite = inviteSnap.data()!;
    const expiry = invite.expiresAt?.toDate?.() as Date | undefined;
    if (invite.revoked === true || invite.usedAt != null || !expiry || expiry.getTime() <= Date.now()) {
      throw new HttpsError("failed-precondition", "Invitation code has expired or has already been used.");
    }
    const targetFlat = normaliseFlatId(invite.flatId);
    const memberRef = db.collection("members").doc(targetFlat);
    const memberSnap = await tx.get(memberRef);
    if (!memberSnap.exists || memberSnap.data()?.active !== true) throw new HttpsError("failed-precondition", "This flat is not available for registration.");
    const assigned = await tx.get(db.collection("users").where("flatId", "==", targetFlat)
      .where("role", "==", "resident").where("active", "==", true).limit(1));
    if (!assigned.empty) throw new HttpsError("already-exists", "This flat already has an active resident account.");

    tx.update(inviteRef, { usedAt: FieldValue.serverTimestamp(), usedBy: uid });
    tx.set(userRef, {
      name, email, flatId: targetFlat, role: "resident", active: true, emailVerified: true,
      createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp()
    });
    return targetFlat;
  });
  await db.collection("auditLogs").add({
    action: "resident_account_activated", flatId, actorUid: uid, createdAt: FieldValue.serverTimestamp()
  });
  return { active: true, flatId, message: "Your resident account is active. You can now sign in." };
});

export const releaseFlatForOwnershipChange = onCall({ region: REGION, enforceAppCheck: true }, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  await requireAdmin(request.auth.uid);
  const flatId = normaliseFlatId(request.data?.flatId);
  const memberRef = db.collection("members").doc(flatId);
  const memberSnap = await memberRef.get();
  if (!memberSnap.exists) throw new HttpsError("not-found", "Flat not found.");

  const residents = await db.collection("users").where("flatId", "==", flatId)
    .where("role", "==", "resident").where("active", "==", true).get();
  if (residents.size > 1) throw new HttpsError("failed-precondition", "More than one active resident is assigned to this flat. Resolve this with the authorised administrator.");

  const oldUids = residents.docs.map((doc) => doc.id);
  for (const uid of oldUids) {
    await getAuth().updateUser(uid, { disabled: true });
    await getAuth().revokeRefreshTokens(uid);
  }

  const batch = db.batch();
  for (const doc of residents.docs) batch.update(doc.ref, {
    active: false, flatId: FieldValue.delete(), deactivatedAt: FieldValue.serverTimestamp(),
    deactivatedBy: request.auth.uid, updatedAt: FieldValue.serverTimestamp()
  });
  batch.update(memberRef, { updatedAt: FieldValue.serverTimestamp(), ownershipChangePending: true });
  batch.set(db.collection("auditLogs").doc(), {
    action: "flat_released_for_ownership_change", flatId, previousResidentUids: oldUids,
    actorUid: request.auth.uid, createdAt: FieldValue.serverTimestamp()
  });
  await batch.commit();

  const invites = await db.collection("residentInvitations").where("flatId", "==", flatId)
    .where("revoked", "==", false).get();
  const revokeBatch = db.batch();
  for (const invite of invites.docs) revokeBatch.update(invite.ref, { revoked: true, revokedAt: FieldValue.serverTimestamp() });
  if (!invites.empty) await revokeBatch.commit();

  return { released: true, flatId, previousAccountCount: oldUids.length,
    message: "Previous access has been disabled. Financial history is preserved. Create a new invitation for the new resident." };
});
