import Cart from '../models/cart.js';
import Menu from '../models/menu.js';

export const getCarts = async (req, res) => {
  try {
    const carts = await Cart.find();
    res.json({success:true,"carts":carts});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching carts', error: error.message });
  }
};

export const getCart = async (req, res) => {
  try {
    const id = req.user?.id;
    if (!id) return res.status(400).json({ message: 'User ID not found in token' });
    
    const cart = await Cart.findOne({ user: id }).populate('items.menu');
    if (!cart) return res.status(404).json({ message: 'You dont have items in cart, click add to cart' });
    res.json({success:true,"cart":cart});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching cart', error: error.message });
  }
};

export const createCart = async (req, res) => {
  try {
    const { user, restaurant, items, total } = req.body;
    if (!user || !restaurant || !items || !total) {
      return res.status(400).json({ message: 'Missing required fields: user, restaurant, items, total' });
    }
    
    const cart = new Cart(req.body);
    await cart.save();
    res.status(201).json({success:true,"cart":cart});
  } catch (error) {
    res.status(400).json({ message: 'Error creating cart', error: error.message });
  }
};


//store cart _id  when user entered  into cart page and update cart when user adds or removes items
export const updateCart = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Cart ID is required' });
    if (!req.body || Object.keys(req.body).length === 0) {
      return res.status(400).json({ message: 'Request body cannot be empty' });
    }
    
    const cart = await Cart.findByIdAndUpdate(id, req.body, { new: true });
    if (!cart) return res.status(404).json({ message: 'Cart not found' });
    res.json({success:true,"cart":cart});
  } catch (error) {
    res.status(400).json({ message: 'Error updating cart', error: error.message });
  }
};

export const deleteCart = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Cart ID is required' });
    
    const cart = await Cart.findByIdAndDelete(id);
    if (!cart) return res.status(404).json({ message: 'Cart not found' });
    res.json({ message: 'Cart deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: 'Error deleting cart', error: error.message });
  }
};

//add item to cart
export const addToCart = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const { menuId, quantity = 1 } = req.body;
    if (!menuId || !quantity) {
      return res.status(400).json({ message: 'Missing required fields: menuId, quantity' });
    }
    
    const menu = await Menu.findById(menuId);
    if (!menu) return res.status(404).json({ message: 'Menu not found' });

    let cart = await Cart.findOne({ user: userId });
    if (!cart) {
      cart = new Cart({
        user: userId,
        restaurant: menu.restaurant_id,
        items: [{ menu: menuId, quantity }],
        total: menu.price * quantity
      });
      await cart.save();
      return res.json({success:true,"cart":cart});
    }

    if (cart.restaurant.toString() !== menu.restaurant_id.toString()) {
      return res.status(400).json({ message: 'Cart contains items from different restaurant. Please clear cart first.' });
    }

    const existingItem = cart.items.find(item => item.menu.toString() === menuId);
    if (existingItem) {
      existingItem.quantity += quantity;
    } else {
      cart.items.push({ menu: menuId, quantity });
    }
    cart.total += menu.price * quantity;
    await cart.save();
    res.json({success:true,"cart":cart});
  } catch (error) {
    res.status(500).json({ message: 'Error adding to cart', error: error.message });
  }
};

// remove item from cart
export const removeFromCart = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const { menuId } = req.body;
    if (!menuId) return res.status(400).json({ message: 'Menu ID is required' });
    
    const cart = await Cart.findOne({ user: userId });
    if (!cart) return res.status(404).json({ message: 'Cart not found' });

    const itemIndex = cart.items.findIndex(item => item.menu.toString() === menuId);
    if (itemIndex === -1) return res.status(404).json({ message: 'Item not in cart' });

    const menu = await Menu.findById(menuId);
    cart.total -= menu.price * cart.items[itemIndex].quantity;
    cart.items.splice(itemIndex, 1);
    await cart.save();
    res.json({success:true,"cart":cart});
  } catch (error) {
    res.status(500).json({ message: 'Error removing from cart', error: error.message });
  }
};

// update quantity
export const updateCartItemQuantity = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const { menuId, quantity } = req.body;
    if (!menuId || !quantity) {
      return res.status(400).json({ message: 'Missing required fields: menuId, quantity' });
    }
    if (quantity <= 0) {
      return res.status(400).json({ message: 'Quantity must be greater than 0' });
    }
    
    const cart = await Cart.findOne({ user: userId });
    if (!cart) return res.status(404).json({ message: 'Cart not found' });

    const item = cart.items.find(item => item.menu.toString() === menuId);
    if (!item) return res.status(404).json({ message: 'Item not in cart' });

    const menu = await Menu.findById(menuId);
    cart.total -= menu.price * item.quantity;
    item.quantity = quantity;
    cart.total += menu.price * quantity;
    await cart.save();
    res.json({success:true,"cart":cart});
  } catch (error) {
    res.status(400).json({ message: 'Error updating cart quantity', error: error.message });
  }
};

// clear cart
export const clearCart = async (req, res) => {
  try {
    const userId = req.user?.id;
    if (!userId) return res.status(400).json({ message: 'User ID not found in token' });
    
    const cart = await Cart.findOneAndDelete({ user: userId });
    if (!cart) return res.status(404).json({ message: 'Cart not found' });
    res.json({ message: 'Cart cleared successfully' });
  } catch (error) {
    res.status(500).json({ message: 'Error clearing cart', error: error.message });
  }
};
