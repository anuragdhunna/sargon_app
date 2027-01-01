#!/usr/bin/env node
/**
 * Safe cleanup script to remove ONLY seeded documents (isSeed == true)
 * for a given hotel tenant before production go-live.
 *
 * Defaults to --dry-run. Requires --execute to actually delete.
 *
 * Usage:
 *   node scripts/cleanup_seed.js --hotel=persona_hotel
 *   node scripts/cleanup_seed.js --hotel=persona_hotel --execute
 */

const args = process.argv.slice(2);
const hotelArg = args.find((a) => a.startsWith('--hotel='));
const hotelId = hotelArg ? hotelArg.split('=')[1].trim() : null;
const shouldExecute = args.includes('--execute');

if (!hotelId) {
  console.error('Error: --hotel=<id> is required.');
  process.exit(1);
}

const TENANT_SUBCOLLECTIONS = [
  'settings',
  'taxRules',
  'serviceChargeRules',
  'tables',
  'rooms',
  'menu_items',
  'vendors',
  'inventory',
  'purchaseOrders',
  'goodsReceipts',
  'loyalty_tiers',
  'point_rules',
  'point_redemptions',
  'customers',
  'offers',
  'happy_hours',
  'bookings',
  'orders',
  'bills',
  'folios',
  'checklists',
  'incidents',
  'hall_features',
  'halls',
  'event_taxes',
  'events',
  'event_pos',
  'event_staff',
  'event_incidents',
  'attendance',
  'notifications',
  'reservations',
  'waitlist',
  'cash_shifts',
  'feedback',
];

async function collectRefs(db) {
  const refs = [];
  const hotelRef = db.collection('hotels').doc(hotelId);

  for (const col of TENANT_SUBCOLLECTIONS) {
    const snap = await hotelRef.collection(col).where('isSeed', '==', true).get();
    snap.forEach((doc) => refs.push(doc.ref));
  }

  for (const rootCol of ['users', 'audit_logs']) {
    const snap = await db
      .collection(rootCol)
      .where('hotelId', '==', hotelId)
      .where('isSeed', '==', true)
      .get();
    snap.forEach((doc) => refs.push(doc.ref));
  }

  const hotelSnap = await hotelRef.get();
  if (hotelSnap.exists && hotelSnap.data().isSeed === true) {
    refs.push(hotelRef);
  }

  return refs;
}

async function main() {
  const admin = require('firebase-admin');
  if (!admin.apps.length) admin.initializeApp();
  const db = admin.firestore();

  const refs = await collectRefs(db);
  if (refs.length === 0) {
    console.log(`No seed documents (isSeed == true) found for hotel "${hotelId}".`);
    return;
  }

  if (!shouldExecute) {
    console.log(`[DRY RUN] Would delete ${refs.length} seed documents for hotel "${hotelId}":`);
    refs.forEach((r) => console.log(`  - ${r.path}`));
    console.log('\nRe-run with --execute to permanently delete these documents.');
    return;
  }

  for (let i = 0; i < refs.length; i += 400) {
    const batch = db.batch();
    for (const ref of refs.slice(i, i + 400)) batch.delete(ref);
    await batch.commit();
  }
  console.log(`Deleted ${refs.length} seed documents for hotel "${hotelId}".`);
}

main().catch((err) => {
  console.error('Cleanup failed:', err);
  process.exit(1);
});
