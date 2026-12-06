import fetch from 'node-fetch';

// Reverse geocode: receive lat/lng from user and return a human-readable address
// GET /api/location/reverse-geocode?lat=..&lng=..
export const reverseGeocode = async (req, res) => {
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

    const apiKey = process.env.OPENCAGE_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ message: 'OpenCage API key not configured' });
    }

    const baseUrl =
      process.env.GEOCODING_BASE_URL ||
      'https://api.opencagedata.com/geocode/v1/json';

    const url = `${baseUrl}?q=${encodeURIComponent(
      `${latitude},${longitude}`
    )}&key=${apiKey}&language=en&no_annotations=1`;

    const response = await fetch(url);

    if (!response.ok) {
      return res.status(502).json({
        message: 'Error from geocoding provider',
        status: response.status,
      });
    }

    const data = await response.json();

    const result = data.results?.[0];

    return res.json({
      success: true,
      latitude,
      longitude,
      address: result?.formatted || null,
      raw: data,
    });
  } catch (error) {
    return res.status(500).json({
      message: 'Error reverse geocoding location',
      error: error.message,
    });
  }
};

