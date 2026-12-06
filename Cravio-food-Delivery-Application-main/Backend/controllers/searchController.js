import Menu from '../models/menu.js';
import Restaurant from '../models/restaurant.js';
import ngeohash from 'ngeohash';

export const search = async (req, res) => {
  try {
    const { query, lat, lng } = req.query;
    if (!query || lat === undefined || lng === undefined) {
      return res.status(400).json({ message: 'Query, lat and lng are required' });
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

    // Find nearby restaurants by name + geohash
    const restaurants = await Restaurant.find({
      name: { $regex: query, $options: 'i' },
      geohash: { $in: regexes },
    });
     

    const menuRestaurants = await Restaurant.find({
      geohash: { $in: regexes },
    });
    const menuRestaurantIds = menuRestaurants.map((r) => r._id);

    // Find dishes (menus) near the user and matching query
    const dishes = await Menu.find({
      name: { $regex: query, $options: 'i' },
      restaurant_id: { $in: menuRestaurantIds },
    });

    res.json({ success: true, dishes, restaurants });
  } catch (error) {
    res.status(500).json({ message: 'Error searching', error: error.message });
  }
};

export const getSearchSuggestions = async (req, res) => {
  try {
    const { query } = req.query;
    if (!query) return res.json([]);

    const restaurants = await Restaurant.find({ name: { $regex: query, $options: 'i' } }).select('name');
    const menus = await Menu.find({ name: { $regex: query, $options: 'i' } }).select('name');

    const suggestions = [
      ...restaurants.map(r => r.name),
      ...menus.map(m => m.name)
    ];

    // Remove duplicates
    const unique = [...new Set(suggestions)];
    res.json({success:true, suggestions:unique});
  } catch (error) {
    res.status(500).json({ message: 'Error getting search suggestions', error: error.message });
  }
};
