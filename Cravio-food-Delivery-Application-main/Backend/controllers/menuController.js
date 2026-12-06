import Menu from '../models/menu.js';
import ngeohash from 'ngeohash';
import Restaurant from '../models/restaurant.js';

export const getMenus = async (req, res) => {
  try {
    const menus = await Menu.find();
    res.json({success:true, "menus":menus});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching menus', error: error.message });
  }
};

// Get menus for restaurants near a given lat/lng (via restaurant geohash)
// GET /api/menus/location?lat=..&lng=..
export const getMenusByLocation = async (req, res) => {
  try {
    const { lat, lng } = req.query;

    if (lat === undefined || lng === undefined) {
      return res.status(400).json({ message: 'lat and lng are required' });
    }

    const latitude = parseFloat(lat);
    const longitude = parseFloat(lng);

    if (Number.isNaN(latitude) || Number.isNaN(longitude)) {
      return res.status(400).json({ message: 'lat and lng must be valid numbers' });
    }

    const precision = 6;
    const centerHash = ngeohash.encode(latitude, longitude, precision);
    const neighbors = ngeohash.neighbors(centerHash);
    const prefixes = [centerHash, ...neighbors];
    const regexes = prefixes.map((p) => new RegExp(`^${p}`));

    // First find nearby restaurants by geohash
    const nearbyRestaurants = await Restaurant.find({
      geohash: { $in: regexes },
    }).select('_id');

    if (!nearbyRestaurants.length) {
      return res
        .status(404)
        .json({ message: 'No restaurants found near this location' });
    }

    const restaurantIds = nearbyRestaurants.map((r) => r._id);

    const menus = await Menu.find({
      restaurant_id: { $in: restaurantIds },
    });

    return res.json({ success: true, menus });
  } catch (error) {
    res.status(500).json({ message: 'Error fetching menus by location', error: error.message });
  }
};
// get all menus of a restaurant
export const getMenusByRestaurant = async (req, res) => {
  try {
    const { restaurant_id }= req.query;
    if (!restaurant_id) {
      return res.status(400).json({ message: 'Restaurant ID is required' });
    }
    
    const menus = await Menu.find({ restaurant_id });
    res.json({success:true,"menus":menus});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching restaurant menus', error: error.message });
  }
};


export const getMenu = async (req, res) => {
  try {
    const { id } = req.query;
    if (!id) return res.status(400).json({ message: 'Menu ID is required' });
    
    const menu = await Menu.findById(id);
    if (!menu) return res.status(404).json({ message: 'Menu not found' });
    res.json({success:true,"menu":menu});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching menu', error: error.message });
  }
};

export const createMenu = async (req, res) => {
  try {
    const { restaurant_id, name, price } = req.body;
    if (!restaurant_id || !name || !price) {
      return res.status(400).json({ message: 'Missing required fields: restaurant_id, name, price' });
    }
    
    const menu = new Menu(req.body);
    await menu.save();
    res.status(201).json({success:true,"menu":menu});
  } catch (error) {
    res.status(400).json({ message: 'Error creating menu', error: error.message });
  }
};

export const updateMenu = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Menu ID is required' });
    if (!req.body || Object.keys(req.body).length === 0) {
      return res.status(400).json({ message: 'Request body cannot be empty' });
    }
    
    const menu = await Menu.findByIdAndUpdate(id, req.body, { new: true });
    if (!menu) return res.status(404).json({ message: 'Menu not found' });
    res.json({success:true,"menu":menu});
  } catch (error) {
    res.status(400).json({ message: 'Error updating menu', error: error.message });
  }
};

export const deleteMenu = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Menu ID is required' });
    
    const menu = await Menu.findByIdAndDelete(id);
    if (!menu) return res.status(404).json({ message: 'Menu not found' });
    res.json({ message: 'Menu deleted successfully' });
  } catch (error) {
    res.status(500).json({ message: 'Error deleting menu', error: error.message });
  }
};
