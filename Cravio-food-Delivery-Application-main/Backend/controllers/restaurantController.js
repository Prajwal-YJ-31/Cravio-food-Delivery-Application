import Restaurant from '../models/restaurant.js';
import ngeohash from 'ngeohash';

export const getRestaurants = async (req, res) => {
  try {
    // get restaurants by name search
    const name = req.params.name;
    if (name) {
      const restaurants = await Restaurant.find({ name: { $regex: name, $options: 'i' } });
      return res.json(restaurants);
    }
    const restaurants = await Restaurant.find();
    res.json({ success: true, restaurants:restaurants});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching restaurants', error: error.message });
  }
};



//get Single restaurant by restaurant id for public access
export const getRestaurantById = async (req, res) => {
  try {
    const { id } = req.query;
    if (!id) return res.status(400).json({ message: 'Restaurant ID is required' }); 
    const restaurant = await Restaurant.findById(id);
    if (!restaurant) return res.status(404).json({ message: 'Restaurant not found' });
    res.json({ success:true, restaurant:restaurant});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching restaurant by ID', error: error.message });
  }
};




//get all restaurants for admin
export const getAllRestaurants = async (req, res) => {
  try {
    const role = req.user?.role;
    if (role !== 'Admin') {
      return res.status(403).json({ message: 'Only admins can access all restaurants' });
    }
    const restaurants = await Restaurant.find();
    res.json({ success: true, restaurants:restaurants});
  }
  catch (error) {
    res.status(500).json({ message: 'Error fetching all restaurants', error: error.message });
  }
};


// Get restaurants near a given lat/lng using geohash + geo coordinates
// Query params: lat, lng, radiusKm (optional, default ~5km via geohash precision)
export const getRestaurantsNearby = async (req, res) => {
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

    // Use a reasonable precision for city-level clustering (~5km)
    const precision = 6;
    const centerHash = ngeohash.encode(latitude, longitude, precision);
    const neighbors = ngeohash.neighbors(centerHash);
    const prefixes = [centerHash, ...neighbors];

    // Find restaurants whose geohash starts with any of the candidate prefixes
    const regexes = prefixes.map((p) => new RegExp(`^${p}`));

    const restaurants = await Restaurant.find({
      geohash: { $in: regexes },
    });

    if (restaurants.length === 0) {
      return res
        .status(404)
        .json({ message: 'No restaurants found near this location' });
    }

    res.json({ success: true, restaurants });
  } catch (error) {
    res
      .status(500)
      .json({ message: 'Error fetching restaurants by location', error: error.message });
  }
};





export const getRestaurant = async (req, res) => {
  try {
    const owner = req.user?.id;
    if (!owner) return res.status(400).json({ message: 'User ID not found in token' });
    
    const restaurant = await Restaurant.findOne({ owner });
    if (!restaurant) return res.status(404).json({ message: 'Restaurant not found for this owner' });
    res.json({ success: true, restaurant:restaurant});
  } catch (error) {
    res.status(500).json({ message: 'Error fetching restaurant', error: error.message });
  }
};

export const createRestaurant = async (req, res) => {
  try {
    const { name, address, latitude, longitude, dineIn, pan, photo } = req.body;
    const owner = req.user?.id;
    
    if (!owner) return res.status(400).json({ message: 'User ID not found in token' });
    if (!name || !address || latitude === undefined || longitude === undefined) {
      return res.status(400).json({ message: 'Missing required fields: name, address, latitude, longitude' });
    }
    
    const latNum = parseFloat(latitude);
    const lngNum = parseFloat(longitude);

    if (Number.isNaN(latNum) || Number.isNaN(lngNum)) {
      return res.status(400).json({ message: 'latitude and longitude must be valid numbers' });
    }

    const existingRestaurant = await Restaurant.findOne({ owner });
    if (existingRestaurant) {
      return res.status(400).json({ message: 'Restaurant already exists for this owner' });
    }

    const geohash = ngeohash.encode(latNum, lngNum, 9);

    const rest = {
      name,
      address,
      owner,
      photo,
      latitude: latNum,
      longitude: lngNum,
      geohash,
      dineIn: !!dineIn,
      pan,
      location: {
        type: 'Point',
        coordinates: [lngNum, latNum],
      },
    };

    const restaurant = new Restaurant(rest);
    await restaurant.save();
    res.status(201).json({ success: true, restaurant:restaurant});
  } catch (error) {
    res.status(400).json({ message: 'Error creating restaurant', error: error.message });
  }
};

export const updateRestaurant = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Restaurant ID is required' });
    if (!req.body || Object.keys(req.body).length === 0) {
      return res.status(400).json({ message: 'Request body cannot be empty' });
    }

    const role = req.user?.role;
    if (role === 'User') {
      return res.status(403).json({ message: 'Only owners can update restaurant details' });
    }

    const updateData = { ...req.body };

    // If latitude/longitude are sent again, recompute geohash + location
    if (
      Object.prototype.hasOwnProperty.call(req.body, 'latitude') &&
      Object.prototype.hasOwnProperty.call(req.body, 'longitude')
    ) {
      const latNum = parseFloat(req.body.latitude);
      const lngNum = parseFloat(req.body.longitude);

      if (Number.isNaN(latNum) || Number.isNaN(lngNum)) {
        return res
          .status(400)
          .json({ message: 'latitude and longitude must be valid numbers' });
      }

      const geohash = ngeohash.encode(latNum, lngNum, 9);

      updateData.latitude = latNum;
      updateData.longitude = lngNum;
      updateData.geohash = geohash;
      updateData.location = {
        type: 'Point',
        coordinates: [lngNum, latNum],
      };
    }

    const restaurant = await Restaurant.findByIdAndUpdate(id, updateData, {
      new: true,
    });
    if (!restaurant) return res.status(404).json({ message: 'Restaurant not found' });
    res.json({ success: true, restaurant:restaurant});
  } catch (error) {
    res.status(400).json({ message: 'Error updating restaurant', error: error.message });
  }
};

export const deleteRestaurant = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ message: 'Restaurant ID is required' });
    
    const role = req.user?.role;
    if (role === 'User') {
      return res.status(403).json({ message: 'Only owners can delete restaurant details' });
    }
    
    const restaurant = await Restaurant.findByIdAndDelete(id);
    if (!restaurant) return res.status(404).json({ message: 'Restaurant not found' });
    res.json({ message: 'Restaurant deleted successfully. Associated menus have been removed.' });
  } catch (error) {
    res.status(500).json({ message: 'Error deleting restaurant', error: error.message });
  }
};
