/*
 * Seeds the first admin, demo staff, shop settings, and sample inventory.
 *
 * Emulator:  npm run seed           (requires firebase emulators:start)
 * Real project: npm run seed:prod   (requires GOOGLE_APPLICATION_CREDENTIALS)
 */
const admin = require('firebase-admin');

const useEmulator =
  process.argv.includes('--emulator') ||
  Boolean(process.env.FIRESTORE_EMULATOR_HOST);

const projectId = process.env.GCLOUD_PROJECT || 'washtag-b1212';

if (useEmulator) {
  process.env.GCLOUD_PROJECT = projectId;
  process.env.FIRESTORE_EMULATOR_HOST =
    process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST =
    process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9099';
} else if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error(
    'For the real project set GOOGLE_APPLICATION_CREDENTIALS to a service ' +
      'account JSON file, or use --emulator.',
  );
  process.exit(1);
}

admin.initializeApp({ projectId });
const auth = admin.auth();
const db = admin.firestore();

const ADMIN_EMAIL = 'admin@washtag.app';
const ADMIN_PASSWORD = 'admin12345';
const STAFF_EMAIL = 'staff@washtag.app';
const STAFF_PASSWORD = 'staff12345';

async function ensureAccount(email, password, name, role) {
  let user;
  try {
    user = await auth.getUserByEmail(email);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    user = await auth.createUser({ email, password, displayName: name });
    console.log(`Created auth account ${email}`);
  }
  await db.doc(`users/${email}`).set(
    {
      name,
      email,
      role,
      active: true,
      uid: user.uid,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  console.log(`Seeded users/${email} (${role})`);
}

async function seedSettings() {
  const ref = db.doc('settings/shop');
  const snapshot = await ref.get();
  const data = {
    shopName: 'WashTag Laundry',
    shopPhone: '09171234567',
    pricePerLoad: 135,
    maxKgPerLoad: 7,
    bleachPrice: 10,
    foldPackPrice: 15,
    defaultTurnaroundHours: 24,
    detergentMlPerLoad: 100,
    bleachMlPerLoad: 50,
    extraFeePresets: [
      { id: 'thick', label: 'Thick items drying fee', amount: 30 },
      { id: 'denim', label: 'Jeans / denim', amount: 15 },
    ],
  };
  if (!snapshot.exists) {
    await ref.set(data);
    console.log('Seeded settings/shop');
  } else {
    console.log('settings/shop already exists; left unchanged');
  }
  await db.doc('public/shop').set(
    {
      shopName: snapshot.exists ? snapshot.data().shopName : data.shopName,
      shopPhone: snapshot.exists ? snapshot.data().shopPhone : data.shopPhone,
    },
    { merge: true },
  );
}

async function seedItem(id, data, quantity) {
  const ref = db.doc(`inventoryItems/${id}`);
  const snapshot = await ref.get();
  if (snapshot.exists) {
    console.log(`inventoryItems/${id} already exists; left unchanged`);
    return;
  }
  await ref.set({ ...data, quantity });
  await ref.collection('stockMovements').doc().set({
    delta: quantity,
    reason: 'restock',
    note: 'Initial demo stock',
    by: 'Seed script',
    at: admin.firestore.Timestamp.now(),
  });
  console.log(`Seeded inventoryItems/${id}`);
}

async function seed() {
  await ensureAccount(ADMIN_EMAIL, ADMIN_PASSWORD, 'Shop Admin', 'admin');
  await ensureAccount(STAFF_EMAIL, STAFF_PASSWORD, 'Demo Staff', 'staff');
  await seedSettings();

  await seedItem(
    'detergent',
    {
      name: 'Laundry detergent',
      category: 'detergent',
      unit: 'ml',
      reorderLevel: 1000,
      unitPrice: null,
      usagePerLoad: 100,
      active: true,
    },
    5000,
  );
  await seedItem(
    'bleach',
    {
      name: 'Bleach',
      category: 'bleach',
      unit: 'ml',
      reorderLevel: 500,
      unitPrice: null,
      usagePerLoad: 50,
      active: true,
    },
    2000,
  );

  const softeners = [
    ['downy', 'Downy', 10],
    ['surf', 'Surf', 8],
    ['tide', 'Tide', 8],
    ['ariel', 'Ariel', 8],
  ];
  for (const [id, name, price] of softeners) {
    await seedItem(
      `softener-${id}`,
      {
        name,
        category: 'softener',
        unit: 'pack',
        reorderLevel: 10,
        unitPrice: price,
        usagePerLoad: null,
        active: true,
      },
      40,
    );
  }

  const counter = db.doc('counters/orders');
  if (!(await counter.get()).exists) {
    await counter.set({ next: 1001 });
    console.log('Seeded counters/orders');
  }

  console.log('\nSeed complete.');
  console.log(`Admin: ${ADMIN_EMAIL} / ${ADMIN_PASSWORD}`);
  console.log(`Staff: ${STAFF_EMAIL} / ${STAFF_PASSWORD}`);
  if (useEmulator) {
    console.log('Target: Firebase Emulator Suite');
  } else {
    console.log(`Target: real project ${projectId}`);
  }
}

seed()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
