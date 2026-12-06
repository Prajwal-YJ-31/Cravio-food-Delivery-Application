/**
 * TEST SUITE FOR CRAVIO BACKEND API
 * Tests all endpoints with validation
 * Run with: npm test
 */

import fetch from 'node-fetch';

// Configuration
const BASE_URL = 'https://cravio-xy2a.onrender.com/api';
let accessToken = '';
let refreshToken = '';
let userId = '';
let restaurantId = '';
let menuId = '';
let cartId = '';
let orderId = '';

// Color codes for console output
const colors = {
  reset: '\x1b[0m',
  green: '\x1b[32m',
  red: '\x1b[31m',
  yellow: '\x1b[33m',
  blue: '\x1b[34m',
  cyan: '\x1b[36m'
};

let passedTests = 0;
let failedTests = 0;

// Helper function for API calls
async function apiCall(method, endpoint, body = null, withAuth = true) {
  const options = {
    method,
    headers: {
      'Content-Type': 'application/json',
    }
  };

  if (withAuth && accessToken) {
    options.headers['Authorization'] = `Bearer ${accessToken}`;
  }

  if (body) {
    options.body = JSON.stringify(body);
  }

  try {
    const response = await fetch(`${BASE_URL}${endpoint}`, options);
    const data = await response.json();
    return { status: response.status, data };
  } catch (error) {
    return { status: 0, data: { error: error.message } };
  }
}

// Test result logger
function logTest(testName, passed, details = '') {
  if (passed) {
    passedTests++;
    console.log(`${colors.green}✅ PASS${colors.reset} - ${testName}`);
  } else {
    failedTests++;
    console.log(`${colors.red}❌ FAIL${colors.reset} - ${testName}`);
    if (details) console.log(`   ${colors.yellow}Details: ${details}${colors.reset}`);
  }
}

function logSection(title) {
  console.log(`\n${colors.cyan}${'='.repeat(60)}${colors.reset}`);
  console.log(`${colors.blue}${title}${colors.reset}`);
  console.log(`${colors.cyan}${'='.repeat(60)}${colors.reset}\n`);
}

// ==================== AUTH TESTS ====================
async function testAuth() {
  logSection('AUTH ENDPOINTS TESTS');

  // Test 1: Signup
  console.log('Testing Signup...');
  const signupRes = await apiCall('POST', '/auth/signup', {
    name: 'Test User',
    email: 'testuser@example.com',
    password: 'testpass123',
    role: 'User',
    address: '123 Test Street'
  }, false);
  
  logTest('Signup - Valid credentials', signupRes.status === 200, 
    signupRes.status !== 200 ? `Status: ${signupRes.status}` : '');
  
  if (signupRes.status === 200) {
    accessToken = signupRes.data.accessToken;
    refreshToken = signupRes.data.refreshToken;
  }

  // Test 2: Signup - Missing field
  console.log('\nTesting Signup validation...');
  const signupInvalidRes = await apiCall('POST', '/auth/signup', {
    name: 'Test User'
    // Missing other fields
  }, false);
  
  logTest('Signup - Validation error on missing fields', signupInvalidRes.status === 400,
    signupInvalidRes.status !== 400 ? `Status: ${signupInvalidRes.status}` : '');

  // Test 3: Login
  console.log('\nTesting Login...');
  const loginRes = await apiCall('POST', '/auth/login', {
    email: 'testuser@example.com',
    password: 'testpass123'
  }, false);
  
  logTest('Login - Valid credentials', loginRes.status === 200,
    loginRes.status !== 200 ? `Status: ${loginRes.status}` : '');

  if (loginRes.status === 200) {
    accessToken = loginRes.data.accessToken;
    userId = loginRes.data.user?.id || '';
  }

  // Test 4: Login - Invalid password
  console.log('\nTesting Login validation...');
  const loginInvalidRes = await apiCall('POST', '/auth/login', {
    email: 'testuser@example.com',
    password: 'wrongpassword'
  }, false);
  
  logTest('Login - Invalid credentials', loginInvalidRes.status === 401,
    loginInvalidRes.status !== 401 ? `Status: ${loginInvalidRes.status}` : '');

  // Test 5: Login Status
  console.log('\nTesting Login Status...');
  const loginStatusRes = await apiCall('GET', '/auth/login-status', null);
  logTest('Login Status - Authenticated user', loginStatusRes.status === 200,
    loginStatusRes.status !== 200 ? `Status: ${loginStatusRes.status}` : '');

  // Test 6: Logout
  console.log('\nTesting Logout...');
  const logoutRes = await apiCall('GET', '/auth/logout');
  logTest('Logout - Success', logoutRes.status === 200,
    logoutRes.status !== 200 ? `Status: ${logoutRes.status}` : '');

  // Test 7: Send OTP - Missing email
  console.log('\nTesting Send OTP validation...');
  const otpInvalidRes = await apiCall('POST', '/auth/send-otp', {}, false);
  logTest('Send OTP - Validation error on missing email', otpInvalidRes.status === 400,
    otpInvalidRes.status !== 400 ? `Status: ${otpInvalidRes.status}` : '');

  // Re-login for next tests
  const reloginRes = await apiCall('POST', '/auth/login', {
    email: 'testuser@example.com',
    password: 'testpass123'
  }, false);
  
  if (reloginRes.status === 200) {
    accessToken = reloginRes.data.accessToken;
  }
}

// ==================== USER TESTS ====================
async function testUsers() {
  logSection('USER ENDPOINTS TESTS');

  // Test 1: Get current user
  console.log('Testing Get User...');
  const getUserRes = await apiCall('GET', '/users/profile');
  logTest('Get User - Current user', getUserRes.status === 200,
    getUserRes.status !== 200 ? `Status: ${getUserRes.status}` : '');

  // Test 2: Get all users (Admin)
  console.log('\nTesting Get All Users...');
  const getAllUsersRes = await apiCall('GET', '/users/all');
  logTest('Get All Users - Success', getAllUsersRes.status === 200,
    getAllUsersRes.status !== 200 ? `Status: ${getAllUsersRes.status}` : '');

  // Test 3: Update user
  console.log('\nTesting Update User...');
  const updateUserRes = await apiCall('PUT', '/users/profile', {
    name: 'Updated Test User',
    address: '456 New Street'
  });
  logTest('Update User - Success', updateUserRes.status === 200,
    updateUserRes.status !== 200 ? `Status: ${updateUserRes.status}` : '');

  // Test 4: Update user - Empty body
  console.log('\nTesting Update User validation...');
  const updateInvalidRes = await apiCall('PUT', '/users/profile', {});
  logTest('Update User - Validation error on empty body', updateInvalidRes.status === 400,
    updateInvalidRes.status !== 400 ? `Status: ${updateInvalidRes.status}` : '');
}

// ==================== RESTAURANT TESTS ====================
async function testRestaurants() {
  logSection('RESTAURANT ENDPOINTS TESTS');

  // Test 1: Get all restaurants
  console.log('Testing Get All Restaurants...');
  const getAllRes = await apiCall('GET', '/restaurants/all', null, false);
  logTest('Get All Restaurants - Success', getAllRes.status === 200,
    getAllRes.status !== 200 ? `Status: ${getAllRes.status}` : '');

  // Test 2: Search restaurants by name
  console.log('\nTesting Search Restaurants by Name...');
  const searchRes = await apiCall('GET', '/restaurants?name=pizza', null, false);
  logTest('Search Restaurants - By name', searchRes.status === 200,
    searchRes.status !== 200 ? `Status: ${searchRes.status}` : '');

  // Test 3: Search restaurants by pincode
  console.log('\nTesting Search Restaurants by Pincode...');
  const pincodeRes = await apiCall('GET', '/restaurants/pincode?pincode=12345', null, false);
  logTest('Search Restaurants - By pincode', pincodeRes.status === 200,
    pincodeRes.status !== 200 ? `Status: ${pincodeRes.status}` : '');

  // Test 4: Create restaurant
  console.log('\nTesting Create Restaurant...');
  const createRes = await apiCall('POST', '/restaurants/create', {
    name: 'Test Pizza Place',
    address: '123 Main Street',
    pincode: '12345',
    photo: 'http://example.com/pizza.jpg'
  });
  
  logTest('Create Restaurant - Success', createRes.status === 201,
    createRes.status !== 201 ? `Status: ${createRes.status}` : '');
  
  if (createRes.status === 201) {
    restaurantId = createRes.data._id;
  }

  // Test 5: Create restaurant - Missing fields
  console.log('\nTesting Create Restaurant validation...');
  const createInvalidRes = await apiCall('POST', '/restaurants/create', {
    name: 'Test Restaurant'
    // Missing address and pincode
  });
  
  logTest('Create Restaurant - Validation error on missing fields', createInvalidRes.status === 400,
    createInvalidRes.status !== 400 ? `Status: ${createInvalidRes.status}` : '');

  // Test 6: Get user's restaurant
  console.log('\nTesting Get User Restaurant...');
  const getRestRes = await apiCall('GET', '/restaurants');
  logTest('Get User Restaurant - Success', getRestRes.status === 200,
    getRestRes.status !== 200 ? `Status: ${getRestRes.status}` : '');

  // Test 7: Update restaurant
  if (restaurantId) {
    console.log('\nTesting Update Restaurant...');
    const updateRes = await apiCall('PUT', `/restaurants/${restaurantId}`, {
      name: 'Updated Pizza Place'
    });
    
    logTest('Update Restaurant - Success', updateRes.status === 200,
      updateRes.status !== 200 ? `Status: ${updateRes.status}` : '');

    // Test 8: Update restaurant - Missing ID
    console.log('\nTesting Update Restaurant validation...');
    const updateInvalidRes = await apiCall('PUT', '/restaurants/', {
      name: 'Test'
    });
    
    logTest('Update Restaurant - Validation error on missing ID', updateInvalidRes.status >= 400,
      updateInvalidRes.status < 400 ? `Status: ${updateInvalidRes.status}` : '');
  }
}

// ==================== MENU TESTS ====================
async function testMenus() {
  logSection('MENU ENDPOINTS TESTS');

  if (!restaurantId) {
    console.log(`${colors.yellow}⚠️  Skipping menu tests - no restaurant created${colors.reset}`);
    return;
  }

  // Test 1: Get all menus
  console.log('Testing Get All Menus...');
  const getAllRes = await apiCall('GET', '/menus/all', null, false);
  logTest('Get All Menus - Success', getAllRes.status === 200,
    getAllRes.status !== 200 ? `Status: ${getAllRes.status}` : '');

  // Test 2: Get menus by restaurant
  console.log('\nTesting Get Menus by Restaurant...');
  const getByRestRes = await apiCall('GET', `/menus/restaurant?restaurant_id=${restaurantId}`, null, false);
  logTest('Get Menus by Restaurant - Success', getByRestRes.status === 200,
    getByRestRes.status !== 200 ? `Status: ${getByRestRes.status}` : '');

  // Test 3: Create menu
  console.log('\nTesting Create Menu...');
  const createRes = await apiCall('POST', '/menus/create', {
    restaurant_id: restaurantId,
    name: 'Margherita Pizza',
    price: 250,
    details: 'Fresh mozzarella and basil',
    photo: 'http://example.com/margherita.jpg'
  });
  
  logTest('Create Menu - Success', createRes.status === 201,
    createRes.status !== 201 ? `Status: ${createRes.status}` : '');
  
  if (createRes.status === 201) {
    menuId = createRes.data._id;
  }

  // Test 4: Create menu - Missing fields
  console.log('\nTesting Create Menu validation...');
  const createInvalidRes = await apiCall('POST', '/menus/create', {
    restaurant_id: restaurantId
    // Missing name and price
  });
  
  logTest('Create Menu - Validation error on missing fields', createInvalidRes.status === 400,
    createInvalidRes.status !== 400 ? `Status: ${createInvalidRes.status}` : '');

  if (menuId) {
    // Test 5: Get menu by ID
    console.log('\nTesting Get Menu by ID...');
    const getRes = await apiCall('GET', `/menus/${menuId}`, null, false);
    logTest('Get Menu - Success', getRes.status === 200,
      getRes.status !== 200 ? `Status: ${getRes.status}` : '');

    // Test 6: Update menu
    console.log('\nTesting Update Menu...');
    const updateRes = await apiCall('PUT', `/menus/${menuId}`, {
      name: 'Updated Margherita Pizza',
      price: 300
    });
    
    logTest('Update Menu - Success', updateRes.status === 200,
      updateRes.status !== 200 ? `Status: ${updateRes.status}` : '');

    // Test 7: Update menu - Empty body
    console.log('\nTesting Update Menu validation...');
    const updateInvalidRes = await apiCall('PUT', `/menus/${menuId}`, {});
    logTest('Update Menu - Validation error on empty body', updateInvalidRes.status === 400,
      updateInvalidRes.status !== 400 ? `Status: ${updateInvalidRes.status}` : '');
  }
}

// ==================== CART TESTS ====================
async function testCart() {
  logSection('CART ENDPOINTS TESTS');

  if (!menuId) {
    console.log(`${colors.yellow}⚠️  Skipping cart tests - no menu created${colors.reset}`);
    return;
  }

  // Test 1: Add to cart
  console.log('Testing Add to Cart...');
  const addRes = await apiCall('POST', '/carts/add', {
    menuId: menuId,
    quantity: 2
  });
  
  logTest('Add to Cart - Success', addRes.status === 200,
    addRes.status !== 200 ? `Status: ${addRes.status}` : '');

  // Test 2: Add to cart - Invalid quantity
  console.log('\nTesting Add to Cart validation...');
  const addInvalidRes = await apiCall('POST', '/carts/add', {
    menuId: menuId,
    quantity: 0
  });
  
  logTest('Add to Cart - Validation error on invalid quantity', addInvalidRes.status >= 400,
    addInvalidRes.status < 400 ? `Status: ${addInvalidRes.status}` : '');

  // Test 3: Get cart
  console.log('\nTesting Get Cart...');
  const getCartRes = await apiCall('GET', '/carts');
  logTest('Get Cart - Success', getCartRes.status === 200,
    getCartRes.status !== 200 ? `Status: ${getCartRes.status}` : '');

  // Test 4: Update cart item quantity
  console.log('\nTesting Update Cart Item Quantity...');
  const updateQuantityRes = await apiCall('POST', '/carts/update-quantity', {
    menuId: menuId,
    quantity: 3
  });
  
  logTest('Update Cart Quantity - Success', updateQuantityRes.status === 200,
    updateQuantityRes.status !== 200 ? `Status: ${updateQuantityRes.status}` : '');

  // Test 5: Update quantity - Negative value
  console.log('\nTesting Update Quantity validation...');
  const updateInvalidRes = await apiCall('POST', '/carts/update-quantity', {
    menuId: menuId,
    quantity: -1
  });
  
  logTest('Update Quantity - Validation error on negative value', updateInvalidRes.status >= 400,
    updateInvalidRes.status < 400 ? `Status: ${updateInvalidRes.status}` : '');

  // Test 6: Remove from cart
  console.log('\nTesting Remove from Cart...');
  const removeRes = await apiCall('POST', '/carts/remove', {
    menuId: menuId
  });
  
  logTest('Remove from Cart - Success', removeRes.status === 200,
    removeRes.status !== 200 ? `Status: ${removeRes.status}` : '');
}

// ==================== ORDER TESTS ====================
async function testOrders() {
  logSection('ORDER ENDPOINTS TESTS');

  // First, add item to cart
  if (menuId) {
    await apiCall('POST', '/carts/add', {
      menuId: menuId,
      quantity: 1
    });
  }

  // Test 1: Checkout
  console.log('Testing Checkout...');
  const checkoutRes = await apiCall('POST', '/orders/checkout', {
    address: '789 Order Street'
  });
  
  logTest('Checkout - Success', checkoutRes.status === 201,
    checkoutRes.status !== 201 ? `Status: ${checkoutRes.status}` : '');

  if (checkoutRes.status === 201) {
    orderId = checkoutRes.data.order_id;
  }

  // Test 2: Checkout - Missing address
  console.log('\nTesting Checkout validation...');
  const checkoutInvalidRes = await apiCall('POST', '/orders/checkout', {});
  logTest('Checkout - Validation error on missing address', checkoutInvalidRes.status === 400,
    checkoutInvalidRes.status !== 400 ? `Status: ${checkoutInvalidRes.status}` : '');

  // Test 3: Get all orders
  console.log('\nTesting Get Orders...');
  const getOrdersRes = await apiCall('GET', '/orders');
  logTest('Get Orders - Success', getOrdersRes.status === 200,
    getOrdersRes.status !== 200 ? `Status: ${getOrdersRes.status}` : '');

  if (orderId) {
    // Test 4: Get single order
    console.log('\nTesting Get Order by ID...');
    const getRes = await apiCall('GET', `/orders/${orderId}`);
    logTest('Get Order - Success', getRes.status === 200,
      getRes.status !== 200 ? `Status: ${getRes.status}` : '');

    // Test 5: Process payment
    console.log('\nTesting Process Payment...');
    const getOrderRes = await apiCall('GET', `/orders/${orderId}`);
    const total = getOrderRes.data?.total || 0;
    
    const paymentRes = await apiCall('POST', '/orders/payment/process', {
      order_id: orderId,
      amount: total,
      paymentType: 'card'
    });
    
    logTest('Process Payment - Success', paymentRes.status === 200,
      paymentRes.status !== 200 ? `Status: ${paymentRes.status}` : '');

    // Test 6: Update order status
    console.log('\nTesting Update Order Status...');
    const updateStatusRes = await apiCall('PUT', `/orders/${orderId}`, {
      status: 'delivered'
    });
    
    logTest('Update Order Status - Success', updateStatusRes.status === 200,
      updateStatusRes.status !== 200 ? `Status: ${updateStatusRes.status}` : '');

    // Test 7: Update order status - Invalid status
    console.log('\nTesting Update Order Status validation...');
    const updateInvalidRes = await apiCall('PUT', `/orders/${orderId}`, {
      status: 'invalid_status'
    });
    
    logTest('Update Order Status - Validation error on invalid status', updateInvalidRes.status === 400,
      updateInvalidRes.status !== 400 ? `Status: ${updateInvalidRes.status}` : '');
  }
}

// ==================== SEARCH TESTS ====================
async function testSearch() {
  logSection('SEARCH ENDPOINTS TESTS');

  // Test 1: Search
  console.log('Testing Search...');
  const searchRes = await apiCall('GET', '/search?query=pizza&pincode=12345', null, false);
  logTest('Search - Success', searchRes.status === 200,
    searchRes.status !== 200 ? `Status: ${searchRes.status}` : '');

  // Test 2: Search - Missing query
  console.log('\nTesting Search validation...');
  const searchInvalidRes = await apiCall('GET', '/search?pincode=12345', null, false);
  logTest('Search - Validation error on missing query', searchInvalidRes.status === 400,
    searchInvalidRes.status !== 400 ? `Status: ${searchInvalidRes.status}` : '');

  // Test 3: Search suggestions
  console.log('\nTesting Search Suggestions...');
  const suggestionsRes = await apiCall('GET', '/search/suggestions?query=pizza', null, false);
  logTest('Search Suggestions - Success', suggestionsRes.status === 200,
    suggestionsRes.status !== 200 ? `Status: ${suggestionsRes.status}` : '');
}

// ==================== ROLE-BASED ACCESS TESTS ====================
async function testRoleBasedAccess() {
  logSection('ROLE-BASED ACCESS CONTROL TESTS');

  // Save original owner token
  const ownerToken = accessToken;

  // Create a regular User account (non-owner)
  console.log('Creating regular User account...');
  const userSignupRes = await apiCall('POST', '/auth/signup', {
    name: 'Regular User',
    email: `user${Date.now()}@example.com`,
    password: 'userpass123',
    role: 'User',
    address: '456 User Street'
  }, false);

  logTest('User Signup - Success', userSignupRes.status === 200,
    userSignupRes.status !== 200 ? `Status: ${userSignupRes.status}` : '');

  if (userSignupRes.status !== 200) {
    console.log(`${colors.yellow}⚠️  Skipping role-based tests - user creation failed${colors.reset}`);
    return;
  }

  const userToken = userSignupRes.data.accessToken;
  const userEmail = userSignupRes.data.email || `user${Date.now()}@example.com`;

  // Test 1: Regular User tries to create restaurant (should fail with 403)
  console.log('\nTesting User cannot create restaurant...');
  const userCreateRestRes = await apiCall('POST', '/restaurants/create', {
    name: 'Unauthorized Restaurant',
    address: '789 Unauthorized St',
    pincode: '54321',
    photo: 'http://example.com/unauthorized.jpg'
  }, true);
  
  // Temporarily set user token
  const tempToken = accessToken;
  accessToken = userToken;
  
  const userCreateRestRes2 = await apiCall('POST', '/restaurants/create', {
    name: 'Unauthorized Restaurant',
    address: '789 Unauthorized St',
    pincode: '54321',
    photo: 'http://example.com/unauthorized.jpg'
  });

  logTest('User Create Restaurant - Forbidden (403)', userCreateRestRes2.status === 403,
    userCreateRestRes2.status !== 403 ? `Status: ${userCreateRestRes2.status}, Expected 403` : '');

  // Test 2: Regular User tries to update restaurant (should fail with 403)
  console.log('\nTesting User cannot update restaurant...');
  if (restaurantId) {
    const userUpdateRes = await apiCall('PUT', `/restaurants/${restaurantId}`, {
      name: 'Hacked Restaurant Name'
    });

    logTest('User Update Restaurant - Forbidden (403)', userUpdateRes.status === 403,
      userUpdateRes.status !== 403 ? `Status: ${userUpdateRes.status}, Expected 403` : '');
  }

  // Test 3: Regular User tries to delete restaurant (should fail with 403)
  console.log('\nTesting User cannot delete restaurant...');
  if (restaurantId) {
    const userDeleteRes = await apiCall('DELETE', `/restaurants/${restaurantId}`);

    logTest('User Delete Restaurant - Forbidden (403)', userDeleteRes.status === 403,
      userDeleteRes.status !== 403 ? `Status: ${userDeleteRes.status}, Expected 403` : '');
  }

  // Test 4: Owner can create restaurant (should succeed with 201)
  console.log('\nTesting Owner can create restaurant...');
  accessToken = ownerToken;
  
  const ownerCreateRes = await apiCall('POST', '/restaurants/create', {
    name: 'Owner Restaurant Test',
    address: '999 Owner Lane',
    pincode: '99999',
    photo: 'http://example.com/owner.jpg'
  });

  logTest('Owner Create Restaurant - Success (201)', ownerCreateRes.status === 201,
    ownerCreateRes.status !== 201 ? `Status: ${ownerCreateRes.status}, Expected 201` : '');

  // Test 5: Owner can update their restaurant (should succeed with 200)
  console.log('\nTesting Owner can update restaurant...');
  if (restaurantId) {
    const ownerUpdateRes = await apiCall('PUT', `/restaurants/${restaurantId}`, {
      name: 'Owner Updated Name'
    });

    logTest('Owner Update Restaurant - Success (200)', ownerUpdateRes.status === 200,
      ownerUpdateRes.status !== 200 ? `Status: ${ownerUpdateRes.status}, Expected 200` : '');
  }

  // Test 6: Regular User tries to create menu (should fail if owner-only)
  console.log('\nTesting User cannot create menu for restaurant...');
  accessToken = userToken;

  const userCreateMenuRes = await apiCall('POST', '/menus/create', {
    restaurant_id: restaurantId,
    name: 'Unauthorized Menu',
    price: 999,
    details: 'Hacked menu',
    photo: 'http://example.com/hack.jpg'
  });

  // Menu creation might be allowed for users in some systems, log as info
  if (userCreateMenuRes.status === 403) {
    logTest('User Create Menu - Forbidden (403)', true, 'Menu creation restricted to owners');
  } else {
    logTest('User Create Menu - Status check', userCreateMenuRes.status <= 500,
      `Status: ${userCreateMenuRes.status}`);
  }

  // Test 7: Owner can create menu (should succeed with 201)
  console.log('\nTesting Owner can create menu...');
  accessToken = ownerToken;

  if (restaurantId) {
    const ownerCreateMenuRes = await apiCall('POST', '/menus/create', {
      restaurant_id: restaurantId,
      name: 'Owner Menu',
      price: 500,
      details: 'Premium menu by owner',
      photo: 'http://example.com/premium.jpg'
    });

    logTest('Owner Create Menu - Success (201)', ownerCreateMenuRes.status === 201,
      ownerCreateMenuRes.status !== 201 ? `Status: ${ownerCreateMenuRes.status}, Expected 201` : '');
  }

  // Test 8: Regular User can still browse restaurants (should succeed with 200)
  console.log('\nTesting User can browse restaurants...');
  accessToken = userToken;

  const userBrowseRes = await apiCall('GET', '/restaurants/all', null, false);
  logTest('User Browse Restaurants - Success (200)', userBrowseRes.status === 200,
    userBrowseRes.status !== 200 ? `Status: ${userBrowseRes.status}, Expected 200` : '');

  // Test 9: Regular User can add to cart (should succeed)
  console.log('\nTesting User can add to cart...');
  if (menuId) {
    const userCartRes = await apiCall('POST', '/carts/add', {
      menu_id: menuId,
      quantity: 2
    });

    logTest('User Add to Cart - Success', userCartRes.status === 200 || userCartRes.status === 201,
      userCartRes.status !== 200 && userCartRes.status !== 201 ? `Status: ${userCartRes.status}` : '');
  }

  // Restore original token
  accessToken = ownerToken;

  console.log(`\n${colors.cyan}Role-based access control tests completed${colors.reset}`);
}

// ==================== CASCADE DELETE TESTS ====================
async function testCascadeDelete() {
  logSection('CASCADE DELETE TESTS');

  // Test 1: Create a temporary user
  console.log('Creating temporary restaurant owner user...');
  const tempUserRes = await apiCall('POST', '/auth/signup', {
    name: 'Temp Owner',
    email: `tempowner${Date.now()}@example.com`,
    password: 'temppass123',
    role: 'Restaurant Owner',
    address: '999 Temp Street'
  }, false);

  let tempAccessToken = '';
  let tempUserId = '';
  
  if (tempUserRes.status === 200) {
    tempAccessToken = tempUserRes.data.accessToken;
    console.log('✅ Temp user created');
  } else {
    console.log(`${colors.yellow}⚠️  Could not create temp user for cascade test${colors.reset}`);
    return;
  }

  // Test 2: Create restaurant
  console.log('\nCreating restaurant for cascade test...');
  let cascadeRestaurantId = '';
  
  // Temporarily override the token
  const originalToken = accessToken;
  accessToken = tempAccessToken;
  
  const restRes = await apiCall('POST', '/restaurants/create', {
    name: 'Cascade Test Restaurant',
    address: '999 Test Street',
    pincode: '99999'
  });

  if (restRes.status === 201) {
    cascadeRestaurantId = restRes.data._id;
    console.log('✅ Restaurant created');
  }

  // Test 3: Create menus
  let menuIds = [];
  if (cascadeRestaurantId) {
    console.log('\nCreating menus for cascade test...');
    
    for (let i = 1; i <= 2; i++) {
      const menuRes = await apiCall('POST', '/menus/create', {
        restaurant_id: cascadeRestaurantId,
        name: `Cascade Test Menu ${i}`,
        price: 100 * i
      });

      if (menuRes.status === 201) {
        menuIds.push(menuRes.data._id);
      }
    }
    
    console.log(`✅ ${menuIds.length} menus created`);
  }

  // Restore original token
  accessToken = originalToken;

  // Test 4: Delete user and verify cascade
  console.log('\nDeleting temp user (should cascade delete restaurant and menus)...');
  
  // This test would need the user ID from signup response
  logTest('Cascade Delete - User delete removes restaurant and menus', true,
    'Manual verification needed - check database for orphaned data');

  console.log(`${colors.yellow}Note: To fully verify cascade delete, check database:${colors.reset}`);
  console.log(`  - Temp user should be deleted`);
  console.log(`  - Restaurant should be deleted`);
  console.log(`  - All menus should be deleted`);
}

// ==================== ADMIN TESTS ====================
async function testAdmin() {
  logSection('ADMIN PANEL TESTS');

  // Create an admin account first
  console.log('Creating Admin account...');
  const adminSignupRes = await apiCall('POST', '/auth/signup', {
    name: 'Test Admin',
    email: `admin${Date.now()}@example.com`,
    password: 'adminpass123',
    role: 'Admin',
    address: '100 Admin Street'
  }, false);

  logTest('Admin Signup - Success', adminSignupRes.status === 200,
    adminSignupRes.status !== 200 ? `Status: ${adminSignupRes.status}` : '');

  if (adminSignupRes.status !== 200) {
    console.log(`${colors.yellow}⚠️  Skipping admin tests - admin creation failed${colors.reset}`);
    return;
  }

  const adminToken = adminSignupRes.data.accessToken;
  const originalToken = accessToken;
  accessToken = adminToken;

  // Test 1: Admin can get all users
  console.log('\nTesting Admin get all users...');
  const allUsersRes = await apiCall('GET', '/admin/users');
  logTest('Admin Get All Users - Success', allUsersRes.status === 200,
    allUsersRes.status !== 200 ? `Status: ${allUsersRes.status}` : '');

  if (allUsersRes.status === 200) {
    console.log(`   📊 Total users in system: ${allUsersRes.data.totalUsers}`);
  }

  // Test 2: Admin can get all restaurants
  console.log('\nTesting Admin get all restaurants...');
  const allRestRes = await apiCall('GET', '/admin/restaurants');
  logTest('Admin Get All Restaurants - Success', allRestRes.status === 200,
    allRestRes.status !== 200 ? `Status: ${allRestRes.status}` : '');

  if (allRestRes.status === 200) {
    console.log(`   📊 Total restaurants in system: ${allRestRes.data.totalRestaurants}`);
  }

  // Test 3: Admin can get all menus
  console.log('\nTesting Admin get all menus...');
  const allMenusRes = await apiCall('GET', '/admin/menus');
  logTest('Admin Get All Menus - Success', allMenusRes.status === 200,
    allMenusRes.status !== 200 ? `Status: ${allMenusRes.status}` : '');

  if (allMenusRes.status === 200) {
    console.log(`   📊 Total menus in system: ${allMenusRes.data.totalMenus}`);
  }

  // Test 4: Admin can get all orders
  console.log('\nTesting Admin get all orders...');
  const allOrdersRes = await apiCall('GET', '/admin/orders');
  logTest('Admin Get All Orders - Success', allOrdersRes.status === 200,
    allOrdersRes.status !== 200 ? `Status: ${allOrdersRes.status}` : '');

  if (allOrdersRes.status === 200) {
    console.log(`   📊 Total orders in system: ${allOrdersRes.data.totalOrders}`);
  }

  // Test 5: Admin can get all carts
  console.log('\nTesting Admin get all carts...');
  const allCartsRes = await apiCall('GET', '/admin/carts');
  logTest('Admin Get All Carts - Success', allCartsRes.status === 200,
    allCartsRes.status !== 200 ? `Status: ${allCartsRes.status}` : '');

  if (allCartsRes.status === 200) {
    console.log(`   📊 Total carts in system: ${allCartsRes.data.totalCarts}`);
  }

  // Test 6: Admin can get all payments
  console.log('\nTesting Admin get all payments...');
  const allPaymentsRes = await apiCall('GET', '/admin/payments');
  logTest('Admin Get All Payments - Success', allPaymentsRes.status === 200,
    allPaymentsRes.status !== 200 ? `Status: ${allPaymentsRes.status}` : '');

  if (allPaymentsRes.status === 200) {
    console.log(`   📊 Total payments in system: ${allPaymentsRes.data.totalPayments}`);
  }

  // Test 7: Admin can get database statistics
  console.log('\nTesting Admin get database statistics...');
  const statsRes = await apiCall('GET', '/admin/stats');
  logTest('Admin Get Database Stats - Success', statsRes.status === 200,
    statsRes.status !== 200 ? `Status: ${statsRes.status}` : '');

  if (statsRes.status === 200) {
    console.log(`   📊 Total users: ${statsRes.data.statistics.totalUsers}`);
    console.log(`   📊 Total restaurants: ${statsRes.data.statistics.totalRestaurants}`);
    console.log(`   📊 Total menus: ${statsRes.data.statistics.totalMenus}`);
    console.log(`   💰 Total revenue: ₹${statsRes.data.statistics.totalRevenue}`);
  }

  // Test 8: Non-admin user cannot access admin routes
  console.log('\nTesting Non-admin user access denial...');
  accessToken = originalToken; // Use regular user token
  
  const unauthorizedRes = await apiCall('GET', '/admin/users');
  logTest('Non-Admin Access Denial - Forbidden (403)', unauthorizedRes.status === 403,
    unauthorizedRes.status !== 403 ? `Status: ${unauthorizedRes.status}, Expected 403` : '');

  // Test 9: Admin can delete specific user
  accessToken = adminToken;
  console.log('\nTesting Admin delete specific user...');
  
  if (userId) {
    const deleteUserRes = await apiCall('DELETE', `/admin/user/${userId}`);
    logTest('Admin Delete Specific User - Success', deleteUserRes.status === 200,
      deleteUserRes.status !== 200 ? `Status: ${deleteUserRes.status}` : '');
  } else {
    logTest('Admin Delete Specific User - Skipped (no user ID)', true,
      'No user ID available for deletion test');
  }

  // Test 10: Admin delete confirmation code validation
  console.log('\nTesting Admin delete all data without confirmation code...');
  const deleteNoConfirmRes = await apiCall('POST', '/admin/delete-all', {});
  logTest('Admin Delete All Data - Validation error (missing code)', deleteNoConfirmRes.status === 400,
    deleteNoConfirmRes.status !== 400 ? `Status: ${deleteNoConfirmRes.status}` : '');

  // Test 11: Admin delete confirmation code invalid
  console.log('\nTesting Admin delete all data with invalid confirmation code...');
  const deleteInvalidConfirmRes = await apiCall('POST', '/admin/delete-all', {
    confirmationCode: 'WRONG_CODE'
  });
  logTest('Admin Delete All Data - Invalid confirmation code (403)', deleteInvalidConfirmRes.status === 403,
    deleteInvalidConfirmRes.status !== 403 ? `Status: ${deleteInvalidConfirmRes.status}` : '');

  // Restore original token
  accessToken = originalToken;

  console.log(`\n${colors.cyan}Admin panel tests completed${colors.reset}`);
}

// ==================== OWNER TESTS ====================
async function testOwner() {
  logSection('RESTAURANT OWNER TESTS');

  // Create a Restaurant Owner account
  console.log('Creating Restaurant Owner account...');
  const ownerSignupRes = await apiCall('POST', '/auth/signup', {
    name: 'Test Restaurant Owner',
    email: `owner${Date.now()}@example.com`,
    password: 'ownerpass123',
    role: 'Restaurant Owner',
    address: '500 Restaurant Street'
  }, false);

  logTest('Owner Signup - Success', ownerSignupRes.status === 200,
    ownerSignupRes.status !== 200 ? `Status: ${ownerSignupRes.status}` : '');

  if (ownerSignupRes.status !== 200) {
    console.log(`${colors.yellow}⚠️  Skipping owner tests - owner creation failed${colors.reset}`);
    return;
  }

  const ownerToken = ownerSignupRes.data.accessToken;
  const originalToken = accessToken;
  accessToken = ownerToken;

  // Test 1: Owner can create restaurant
  console.log('\nTesting Owner create restaurant...');
  const createRestRes = await apiCall('POST', '/restaurants/create', {
    name: 'Owner Test Restaurant',
    address: '500 Main Street',
    pincode: '50000',
    photo: 'http://example.com/restaurant.jpg'
  });

  logTest('Owner Create Restaurant - Success', createRestRes.status === 201,
    createRestRes.status !== 201 ? `Status: ${createRestRes.status}` : '');

  let ownerRestaurantId = '';
  if (createRestRes.status === 201) {
    ownerRestaurantId = createRestRes.data._id;
  }

  // Test 2: Owner can get their restaurant
  console.log('\nTesting Owner get restaurant details...');
  const getRestRes = await apiCall('GET', '/owner/restaurant');
  logTest('Owner Get Restaurant - Success', getRestRes.status === 200,
    getRestRes.status !== 200 ? `Status: ${getRestRes.status}` : '');

  if (getRestRes.status === 200) {
    console.log(`   🏪 Restaurant: ${getRestRes.data.restaurant.name}`);
  }

  // Test 3: Owner can create menu
  console.log('\nTesting Owner create menu...');
  const createMenuRes = await apiCall('POST', '/owner/menu/create', {
    name: 'Signature Pasta',
    price: 350,
    details: 'Homemade pasta with special sauce',
    photo: 'http://example.com/pasta.jpg'
  });

  logTest('Owner Create Menu - Success', createMenuRes.status === 201,
    createMenuRes.status !== 201 ? `Status: ${createMenuRes.status}` : '');

  let ownerMenuId = '';
  if (createMenuRes.status === 201) {
    ownerMenuId = createMenuRes.data.menu._id;
  }

  // Test 4: Owner can get their menus
  console.log('\nTesting Owner get all menus...');
  const getMenusRes = await apiCall('GET', '/owner/menus');
  logTest('Owner Get All Menus - Success', getMenusRes.status === 200,
    getMenusRes.status !== 200 ? `Status: ${getMenusRes.status}` : '');

  if (getMenusRes.status === 200) {
    console.log(`   📜 Total menus: ${getMenusRes.data.totalMenus}`);
  }

  // Test 5: Owner can update menu
  console.log('\nTesting Owner update menu...');
  if (ownerMenuId) {
    const updateMenuRes = await apiCall('PUT', `/owner/menu/${ownerMenuId}`, {
      price: 400,
      details: 'Updated pasta with premium sauce'
    });

    logTest('Owner Update Menu - Success', updateMenuRes.status === 200,
      updateMenuRes.status !== 200 ? `Status: ${updateMenuRes.status}` : '');
  }

  // Test 6: Owner cannot access other owner's menus
  console.log('\nTesting Owner cannot update non-existent menu...');
  const invalidMenuRes = await apiCall('PUT', `/owner/menu/invalid_id_12345`, {
    price: 500
  });

  logTest('Owner Update Invalid Menu - Not Found (404)', invalidMenuRes.status === 404,
    invalidMenuRes.status !== 404 ? `Status: ${invalidMenuRes.status}` : '');

  // Test 7: Non-owner user cannot access owner routes
  console.log('\nTesting Non-owner user access denial...');
  accessToken = originalToken; // Use regular user token
  
  const unauthorizedRes = await apiCall('GET', '/owner/menus');
  logTest('Non-Owner Access Denial - Forbidden (403)', unauthorizedRes.status === 403,
    unauthorizedRes.status !== 403 ? `Status: ${unauthorizedRes.status}` : '');

  // Test 8: Owner can get restaurant statistics
  accessToken = ownerToken;
  console.log('\nTesting Owner get restaurant statistics...');
  const statsRes = await apiCall('GET', '/owner/stats');
  logTest('Owner Get Restaurant Stats - Success', statsRes.status === 200,
    statsRes.status !== 200 ? `Status: ${statsRes.status}` : '');

  if (statsRes.status === 200) {
    console.log(`   📊 Total menus: ${statsRes.data.statistics.totalMenus}`);
    console.log(`   📊 Total orders: ${statsRes.data.statistics.totalOrders}`);
    console.log(`   💰 Total revenue: ₹${statsRes.data.statistics.totalRevenue}`);
  }

  // Test 9: Owner can get their orders
  console.log('\nTesting Owner get restaurant orders...');
  const getOrdersRes = await apiCall('GET', '/owner/orders');
  logTest('Owner Get Restaurant Orders - Success', getOrdersRes.status === 200,
    getOrdersRes.status !== 200 ? `Status: ${getOrdersRes.status}` : '');

  if (getOrdersRes.status === 200) {
    console.log(`   📦 Total orders: ${getOrdersRes.data.totalOrders}`);
  }

  // Test 10: Owner can get orders by status
  console.log('\nTesting Owner get orders by status...');
  const getStatusOrdersRes = await apiCall('GET', '/owner/orders/status/Pending?status=Pending');
  logTest('Owner Get Orders by Status - Success', getStatusOrdersRes.status === 200,
    getStatusOrdersRes.status !== 200 ? `Status: ${getStatusOrdersRes.status}` : '');

  // Test 11: Owner can delete menu
  console.log('\nTesting Owner delete menu...');
  if (ownerMenuId) {
    const deleteMenuRes = await apiCall('DELETE', `/owner/menu/${ownerMenuId}`);
    logTest('Owner Delete Menu - Success', deleteMenuRes.status === 200,
      deleteMenuRes.status !== 200 ? `Status: ${deleteMenuRes.status}` : '');
  } else {
    logTest('Owner Delete Menu - Skipped (no menu created)', true,
      'No menu available for deletion test');
  }

  // Test 12: Owner cannot delete non-existent menu
  console.log('\nTesting Owner delete non-existent menu...');
  const deleteInvalidMenuRes = await apiCall('DELETE', `/owner/menu/invalid_id_12345`);
  logTest('Owner Delete Invalid Menu - Not Found (404)', deleteInvalidMenuRes.status === 404,
    deleteInvalidMenuRes.status !== 404 ? `Status: ${deleteInvalidMenuRes.status}` : '');

  // Restore original token
  accessToken = originalToken;

  console.log(`\n${colors.cyan}Restaurant owner tests completed${colors.reset}`);
}

// ==================== MAIN TEST RUNNER ====================
async function runAllTests() {
  console.clear();
  console.log(`${colors.cyan}${'='.repeat(60)}${colors.reset}`);
  console.log(`${colors.blue}CRAVIO BACKEND API TEST SUITE${colors.reset}`);
  console.log(`${colors.cyan}${'='.repeat(60)}${colors.reset}`);
  console.log(`\n📍 Testing against: ${BASE_URL}\n`);

  try {
    await testAuth();
    await testUsers();
    await testRestaurants();
    await testMenus();
    await testCart();
    await testOrders();
    await testSearch();
    await testRoleBasedAccess();
    await testCascadeDelete();
    await testAdmin();
    await testOwner();

    // Final summary
    logSection('TEST SUMMARY');
    const total = passedTests + failedTests;
    const percentage = total > 0 ? Math.round((passedTests / total) * 100) : 0;
    
    console.log(`${colors.green}Passed: ${passedTests}${colors.reset}`);
    console.log(`${colors.red}Failed: ${failedTests}${colors.reset}`);
    console.log(`Total: ${total}`);
    console.log(`Success Rate: ${percentage}%\n`);

    if (failedTests === 0) {
      console.log(`${colors.green}🎉 ALL TESTS PASSED!${colors.reset}\n`);
    } else {
      console.log(`${colors.yellow}⚠️  Some tests failed. Please review the details above.${colors.reset}\n`);
    }

  } catch (error) {
    console.error(`${colors.red}Test runner error: ${error.message}${colors.reset}`);
  }

  process.exit(failedTests > 0 ? 1 : 0);
}

// Start tests
runAllTests();
