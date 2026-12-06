import fetch from 'node-fetch';

// Simple PAN format validation (India-specific)
const PAN_REGEX = /^[A-Z]{5}[0-9]{4}[A-Z]$/;

// Mock PAN verification - always returns success
// POST /api/kyc/pan/verify
// body: { pan, consent, reason }
export const verifyPan = async (req, res) => {
  try {
    const { pan, consent, reason } = req.body || {};

    // Basic validation
    if (!pan || !consent || !reason) {
      return res
        .status(400)
        .json({ message: 'pan, consent and reason are required' });
    }

    // Validate PAN format (AAAAA1111A)
    if (!PAN_REGEX.test(pan)) {
      return res.status(400).json({ message: 'Invalid PAN format' });
    }

    // Validate consent
    if (String(consent).toUpperCase() !== 'Y') {
      return res
        .status(400)
        .json({ message: 'Consent must be Y as per compliance' });
    }

    console.log('PAN verification mock - always returning success for PAN:', pan.toUpperCase());

    // Always return success for mock implementation
    return res.json({
      success: true,
      verificationStatus: 'success',
      setuResponse: {
        verification: 'success',
        message: 'PAN verified successfully (mock implementation)',
        pan: pan.toUpperCase(),
        mock: true,
        timestamp: new Date().toISOString(),
      },
    });
  } catch (error) {
    return res.status(500).json({
      message: 'Error in PAN verification',
      error: error.message,
    });
  }
};

