const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  Timestamp,
  collection,
  getDocs,
  limit,
  query,
  where,
} = require('@firebase/firestore');

const PROJECT_ID = process.env.GCLOUD_PROJECT || 'washtag-b1212';
const TOKEN = 'a'.repeat(32);
let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, 'firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });

  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.doc('users/staff@washtag.app').set({
      name: 'Staff User',
      email: 'staff@washtag.app',
      role: 'staff',
      active: true,
      uid: 'staff-uid',
    });
    await db.doc('users/admin@washtag.app').set({
      name: 'Admin User',
      email: 'admin@washtag.app',
      role: 'admin',
      active: true,
      uid: 'admin-uid',
    });
    await db.doc('users/inactive@washtag.app').set({
      name: 'Inactive User',
      email: 'inactive@washtag.app',
      role: 'staff',
      active: false,
      uid: 'inactive-uid',
    });
    await db.doc('tracking/' + TOKEN).set({
      orderNumber: 1001,
      firstName: 'Maria',
      maskedPhone: '09XX-XXX-**21',
      shopName: 'WashTag Laundry',
      shopPhone: '09171234567',
      weightKg: 4.5,
      loads: 1,
      summary: 'Wash, dry, Downy x1',
      status: 'received',
      estimatedReadyAt: Timestamp.fromDate(new Date(Date.now() + 86400000)),
      estimatedTotal: 145,
      total: 145,
      priceFinal: false,
      paymentNote: 'cash_at_pickup',
      updatedAt: Timestamp.now(),
      expiresAt: null,
    });
    await db.doc('tracking/' + 'b'.repeat(32)).set({
      orderNumber: 1002,
      firstName: 'Old',
      status: 'claimed',
      priceFinal: true,
      total: 175,
      updatedAt: Timestamp.now(),
      expiresAt: Timestamp.fromDate(new Date(Date.now() - 60000)),
    });
    await db.doc('orders/order1').set({
      orderNumber: 1001,
      customerName: 'Maria Santos',
      trackingToken: TOKEN,
      createdAt: Timestamp.now(),
    });
    await db.doc('settings/shop').set({
      shopName: 'WashTag Laundry',
      pricePerLoad: 135,
      maxKgPerLoad: 7,
    });
    await db.doc('public/shop').set({
      shopName: 'WashTag Laundry',
      shopPhone: '09171234567',
    });
    await db.doc('counters/orders').set({ next: 1002 });
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.doc('users/staff@washtag.app').set({
      email: 'staff@washtag.app',
      role: 'staff',
      active: true,
      uid: 'staff-uid',
    });
    await db.doc('users/admin@washtag.app').set({
      email: 'admin@washtag.app',
      role: 'admin',
      active: true,
      uid: 'admin-uid',
    });
    await db.doc('users/inactive@washtag.app').set({
      email: 'inactive@washtag.app',
      role: 'staff',
      active: false,
      uid: 'inactive-uid',
    });
    await db.doc('tracking/' + TOKEN).set({
      orderNumber: 1001,
      firstName: 'Maria',
      status: 'received',
      priceFinal: false,
      total: 145,
      updatedAt: Timestamp.now(),
      expiresAt: null,
    });
    await db.doc('tracking/' + 'b'.repeat(32)).set({
      orderNumber: 1002,
      status: 'claimed',
      priceFinal: true,
      total: 175,
      updatedAt: Timestamp.now(),
      expiresAt: Timestamp.fromDate(new Date(Date.now() - 60000)),
    });
    await db.doc('orders/order1').set({
      orderNumber: 1001,
      customerName: 'Maria Santos',
      trackingToken: TOKEN,
      createdAt: Timestamp.now(),
    });
    await db.doc('settings/shop').set({
      shopName: 'WashTag Laundry',
      pricePerLoad: 135,
    });
    await db.doc('public/shop').set({
      shopName: 'WashTag Laundry',
      shopPhone: '09171234567',
    });
  });
});

function visitor() {
  return testEnv.unauthenticatedContext().firestore();
}

function staff() {
  return testEnv
    .authenticatedContext('staff-uid', { email: 'staff@washtag.app' })
    .firestore();
}

function admin() {
  return testEnv
    .authenticatedContext('admin-uid', { email: 'admin@washtag.app' })
    .firestore();
}

function inactive() {
  return testEnv
    .authenticatedContext('inactive-uid', { email: 'inactive@washtag.app' })
    .firestore();
}

describe('tracking security', () => {
  it('lets a visitor get one tracking doc by exact token', async () => {
    await assertSucceeds(visitor().doc('tracking/' + TOKEN).get());
  });

  it('denies listing the tracking collection', async () => {
    await assertFails(visitor().collection('tracking').get());
    await assertFails(staff().collection('tracking').get());
  });

  it('denies an expired tracking token', async () => {
    await assertFails(visitor().doc('tracking/' + 'b'.repeat(32)).get());
  });

  it('denies visitors reading orders', async () => {
    await assertFails(visitor().doc('orders/order1').get());
    await assertFails(visitor().collection('orders').get());
  });

  it('allows active staff to read orders', async () => {
    await assertSucceeds(staff().doc('orders/order1').get());
    await assertSucceeds(staff().collection('orders').get());
  });

  it('denies signed-out tracking-token order queries', async () => {
    const orderQuery = query(
      collection(visitor(), 'orders'),
      where('trackingToken', '==', TOKEN),
      limit(1),
    );
    await assertFails(getDocs(orderQuery));
  });

  it('allows active staff to query orders by tracking token', async () => {
    const orderQuery = query(
      collection(staff(), 'orders'),
      where('trackingToken', '==', TOKEN),
      limit(1),
    );
    await assertSucceeds(getDocs(orderQuery));
  });

  it('denies deactivated staff', async () => {
    await assertFails(inactive().doc('orders/order1').get());
    await assertFails(inactive().doc('settings/shop').get());
  });

  it('allows staff to write tracking but nobody to read the list', async () => {
    await assertSucceeds(
      staff().doc('tracking/' + 'c'.repeat(32)).set({
        orderNumber: 1003,
        status: 'received',
        total: 135,
        updatedAt: Timestamp.now(),
        expiresAt: null,
      }),
    );
    await assertFails(visitor().collection('tracking').get());
  });

  it('validates the tracking token when creating an order', async () => {
    await assertFails(
      staff().doc('orders/bad').set({ trackingToken: 'short' }),
    );
    await assertSucceeds(
      staff().doc('orders/good').set({ trackingToken: 'c'.repeat(32) }),
    );
  });

  it('does not let an order update change its tracking token', async () => {
    await assertSucceeds(
      staff().doc('orders/order1').update({ status: 'washing' }),
    );
    await assertFails(
      staff()
        .doc('orders/order1')
        .update({ trackingToken: 'd'.repeat(32) }),
    );
  });

  it('denies deleting orders, even for admin, so tracking is not orphaned', async () => {
    await assertFails(staff().doc('orders/order1').delete());
    await assertFails(admin().doc('orders/order1').delete());
    await assertSucceeds(staff().doc('orders/order1').get());
  });
});

describe('settings and users security', () => {
  it('lets staff read settings but not write them', async () => {
    await assertSucceeds(staff().doc('settings/shop').get());
    await assertFails(staff().doc('settings/shop').update({ shopName: 'X' }));
  });

  it('lets admin write settings', async () => {
    await assertSucceeds(
      admin().doc('settings/shop').update({ shopName: 'New Shop' }),
    );
  });

  it('does not let staff write users', async () => {
    await assertFails(
      staff().doc('users/new@washtag.app').set({
        email: 'new@washtag.app',
        role: 'staff',
        active: true,
      }),
    );
  });

  it('lets admin add and deactivate staff', async () => {
    await assertSucceeds(
      admin().doc('users/new@washtag.app').set({
        email: 'new@washtag.app',
        role: 'staff',
        active: true,
      }),
    );
    await assertSucceeds(
      admin().doc('users/new@washtag.app').update({ active: false }),
    );
  });

  it('lets a user link only their own uid', async () => {
    await assertSucceeds(
      staff()
        .doc('users/staff@washtag.app')
        .update({ uid: 'staff-uid' }),
    );
    await assertFails(
      staff()
        .doc('users/staff@washtag.app')
        .update({ role: 'admin' }),
    );
  });

  it('lets a signed-in user check their own uid record', async () => {
    const unknown = testEnv
      .authenticatedContext('new-uid', { email: 'new@washtag.app' })
      .firestore();
    await assertSucceeds(unknown.doc('users/new-uid').get());
    await assertFails(unknown.doc('users/admin@washtag.app').get());
  });

  it('allows anyone to read the public shop card', async () => {
    await assertSucceeds(visitor().doc('public/shop').get());
  });
});

describe('inventory security', () => {
  it('lets staff read and write inventory', async () => {
    await assertSucceeds(
      staff().doc('inventoryItems/detergent').set({
        name: 'Detergent',
        category: 'detergent',
        quantity: 1000,
        reorderLevel: 100,
      }),
    );
    await assertSucceeds(staff().doc('inventoryItems/detergent').get());
  });

  it('denies visitors inventory', async () => {
    await assertFails(visitor().doc('inventoryItems/detergent').get());
  });
});
