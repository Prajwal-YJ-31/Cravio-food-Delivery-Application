"""
FastAPI Service for Fake Review Detection and Trust Score Calculation
"""

from fastapi import FastAPI, HTTPException, Header, Depends
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import Optional, List
import os
from dotenv import load_dotenv
import pickle
import numpy as np
from datetime import datetime
import logging

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Fake Review Detection API", version="1.0.0")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Configure appropriately for production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# API Key validation
API_KEY = os.getenv("API_KEY", "default-api-key-change-in-production")

def verify_api_key(x_api_key: str = Header(...)):
    if x_api_key != API_KEY:
        raise HTTPException(status_code=401, detail="Invalid API Key")
    return x_api_key

# Load ML model (placeholder - replace with actual model)
MODEL_PATH = os.getenv("MODEL_PATH", "./models/fake_review_detector.pkl")
model = None

def load_model():
    global model
    try:
        if os.path.exists(MODEL_PATH):
            with open(MODEL_PATH, 'rb') as f:
                model = pickle.load(f)
            logger.info("Model loaded successfully")
        else:
            logger.warning(f"Model file not found at {MODEL_PATH}. Using default scoring.")
    except Exception as e:
        logger.error(f"Error loading model: {e}. Using default scoring.")

# Load model on startup
@app.on_event("startup")
async def startup_event():
    load_model()

# Request/Response Models
class UserMetadata(BaseModel):
    is_verified: bool = False
    user_label: Optional[str] = None
    account_age_days: int = 0
    total_orders: int = 0
    orders_with_restaurant: int = 0
    average_rating_given: Optional[float] = None

class ReviewMetadata(BaseModel):
    time_since_order_minutes: int = 30
    review_length: int = 0
    has_emoji: bool = False
    sentiment_score: Optional[float] = None

class ReviewAnalysisRequest(BaseModel):
    review_id: str
    rating: int = Field(..., ge=1, le=5)
    comment: Optional[str] = None
    user_id: str
    restaurant_id: str
    order_id: str
    device_id: Optional[str] = None
    ip_address: Optional[str] = None
    user_metadata: UserMetadata
    review_metadata: ReviewMetadata

class ReviewAnalysisResponse(BaseModel):
    review_id: str
    fake_probability: float = Field(..., ge=0, le=1)
    trust_score: float = Field(..., ge=0, le=1)
    confidence: float = Field(..., ge=0, le=1)
    is_fake: bool
    features: dict
    model_version: str = "1.0.0"

class BatchReviewRequest(BaseModel):
    reviews: List[ReviewAnalysisRequest]

class BatchReviewResponse(BaseModel):
    results: List[ReviewAnalysisResponse]

# Feature Engineering Functions
def extract_features(request: ReviewAnalysisRequest) -> dict:
    """Extract features from review data"""
    features = {}
    
    # User features
    features['user_verified'] = 1 if request.user_metadata.is_verified else 0
    features['user_label_verified'] = 1 if request.user_metadata.user_label == 'verified' else 0
    features['user_label_frequent'] = 1 if request.user_metadata.user_label == 'frequent_customer' else 0
    features['account_age_days'] = request.user_metadata.account_age_days
    features['total_orders'] = request.user_metadata.total_orders
    features['orders_with_restaurant'] = request.user_metadata.orders_with_restaurant
    features['avg_rating_given'] = request.user_metadata.average_rating_given or 3.0
    
    # Review content features
    features['rating'] = request.rating
    features['comment_length'] = len(request.comment) if request.comment else 0
    features['has_comment'] = 1 if request.comment else 0
    features['has_emoji'] = 1 if request.review_metadata.has_emoji else 0
    features['sentiment_score'] = request.review_metadata.sentiment_score or 0.5
    features['time_since_order'] = request.review_metadata.time_since_order_minutes
    
    # Behavioral features (would need database access for full implementation)
    features['device_id_present'] = 1 if request.device_id else 0
    features['ip_address_present'] = 1 if request.ip_address else 0
    
    return features

def calculate_trust_score(request: ReviewAnalysisRequest, fake_prob: float) -> float:
    """Calculate trust score based on multiple factors"""
    score = 0.5  # Base score
    
    # User verification (20%)
    if request.user_metadata.is_verified:
        score += 0.2
    if request.user_metadata.user_label == 'verified':
        score += 0.1
    
    # Account history (15%)
    if request.user_metadata.total_orders > 5:
        score += 0.05
    if request.user_metadata.orders_with_restaurant > 2:
        score += 0.05
    if request.user_metadata.account_age_days > 30:
        score += 0.05
    
    # Content quality (20%)
    if request.comment and len(request.comment) > 20:
        score += 0.1
    if request.review_metadata.sentiment_score and request.review_metadata.sentiment_score > 0.5:
        score += 0.1
    
    # Behavioral patterns (20%)
    if request.review_metadata.time_since_order_minutes >= 30:
        score += 0.1  # Not rushed
    if not request.review_metadata.has_emoji:
        score += 0.05  # Less likely spam
    if request.rating >= 3 and request.rating <= 4:
        score += 0.05  # Moderate ratings are more trustworthy
    
    # Network analysis (15%) - would need database for full implementation
    # For now, penalize if fake probability is high
    score -= fake_prob * 0.15
    
    return max(0.0, min(1.0, score))

def predict_fake_review(features: dict) -> tuple:
    """Predict if review is fake using ML model or default logic"""
    if model is not None:
        try:
            # Convert features to array format expected by model
            feature_array = np.array([[
                features['user_verified'],
                features['user_label_verified'],
                features['account_age_days'],
                features['total_orders'],
                features['orders_with_restaurant'],
                features['rating'],
                features['comment_length'],
                features['has_comment'],
                features['sentiment_score'],
                features['time_since_order']
            ]])
            
            fake_prob = float(model.predict_proba(feature_array)[0][1])
            confidence = float(model.predict_proba(feature_array)[0].max())
            is_fake = fake_prob > 0.5
            
            return fake_prob, confidence, is_fake
        except Exception as e:
            logger.error(f"Model prediction error: {e}")
    
    # Default logic if model not available
    fake_prob = 0.0
    confidence = 0.5
    
    # Heuristic-based detection
    if features['user_verified'] == 0 and features['account_age_days'] < 1:
        fake_prob += 0.3
    if features['comment_length'] < 10 and features['rating'] == 5:
        fake_prob += 0.2
    if features['time_since_order'] < 5:
        fake_prob += 0.2
    if features['total_orders'] == 0:
        fake_prob += 0.1
    
    fake_prob = min(1.0, fake_prob)
    is_fake = fake_prob > 0.5
    confidence = 0.7 if fake_prob > 0.7 or fake_prob < 0.3 else 0.5
    
    return fake_prob, confidence, is_fake

# API Endpoints
@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "model_loaded": model is not None,
        "timestamp": datetime.now().isoformat()
    }

@app.post("/analyze-review", response_model=ReviewAnalysisResponse)
async def analyze_review(
    request: ReviewAnalysisRequest,
    api_key: str = Depends(verify_api_key)
):
    """Analyze a single review for fake detection"""
    try:
        # Extract features
        features = extract_features(request)
        
        # Predict fake probability
        fake_prob, confidence, is_fake = predict_fake_review(features)
        
        # Calculate trust score
        trust_score = calculate_trust_score(request, fake_prob)
        
        return ReviewAnalysisResponse(
            review_id=request.review_id,
            fake_probability=fake_prob,
            trust_score=trust_score,
            confidence=confidence,
            is_fake=is_fake,
            features={
                "user_trust_score": 0.8 if request.user_metadata.is_verified else 0.5,
                "content_analysis_score": 0.9 if request.comment and len(request.comment) > 20 else 0.6,
                "behavioral_score": 0.85 if request.review_metadata.time_since_order_minutes >= 30 else 0.6
            },
            model_version="1.0.0"
        )
    except Exception as e:
        logger.error(f"Error analyzing review: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/batch-analyze", response_model=BatchReviewResponse)
async def batch_analyze(
    request: BatchReviewRequest,
    api_key: str = Depends(verify_api_key)
):
    """Analyze multiple reviews in batch"""
    results = []
    for review_request in request.reviews:
        try:
            features = extract_features(review_request)
            fake_prob, confidence, is_fake = predict_fake_review(features)
            trust_score = calculate_trust_score(review_request, fake_prob)
            
            results.append(ReviewAnalysisResponse(
                review_id=review_request.review_id,
                fake_probability=fake_prob,
                trust_score=trust_score,
                confidence=confidence,
                is_fake=is_fake,
                features={},
                model_version="1.0.0"
            ))
        except Exception as e:
            logger.error(f"Error analyzing review {review_request.review_id}: {e}")
            # Continue with other reviews
    
    return BatchReviewResponse(results=results)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
