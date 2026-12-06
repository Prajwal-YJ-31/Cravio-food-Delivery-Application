"""
Training script for fake review detection model
This is a template - you need to collect and label your data first
"""

import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import classification_report, confusion_matrix, roc_auc_score
import pickle
import os

# TODO: Load your labeled dataset
# The dataset should have columns matching the features extracted in main.py
# and a 'is_fake' label column (0 = genuine, 1 = fake)

def load_data(filepath):
    """Load training data from CSV"""
    df = pd.read_csv(filepath)
    return df

def prepare_features(df):
    """Prepare features for training"""
    feature_columns = [
        'user_verified',
        'user_label_verified',
        'account_age_days',
        'total_orders',
        'orders_with_restaurant',
        'rating',
        'comment_length',
        'has_comment',
        'sentiment_score',
        'time_since_order'
    ]
    
    X = df[feature_columns].values
    y = df['is_fake'].values
    
    return X, y

def train_model(X_train, y_train):
    """Train ensemble model"""
    # Random Forest
    rf = RandomForestClassifier(
        n_estimators=100,
        max_depth=20,
        min_samples_split=5,
        min_samples_leaf=2,
        random_state=42,
        class_weight='balanced'
    )
    
    # Gradient Boosting
    gb = GradientBoostingClassifier(
        n_estimators=100,
        learning_rate=0.1,
        max_depth=10,
        random_state=42
    )
    
    # Train both models
    print("Training Random Forest...")
    rf.fit(X_train, y_train)
    
    print("Training Gradient Boosting...")
    gb.fit(X_train, y_train)
    
    return rf, gb

def evaluate_model(model, X_test, y_test, model_name):
    """Evaluate model performance"""
    y_pred = model.predict(X_test)
    y_pred_proba = model.predict_proba(X_test)[:, 1]
    
    print(f"\n{model_name} Performance:")
    print(classification_report(y_test, y_pred))
    print(f"ROC-AUC Score: {roc_auc_score(y_test, y_pred_proba):.4f}")
    print(f"Confusion Matrix:\n{confusion_matrix(y_test, y_pred)}")
    
    return {
        'predictions': y_pred,
        'probabilities': y_pred_proba,
        'roc_auc': roc_auc_score(y_test, y_pred_proba)
    }

def main():
    # TODO: Replace with your actual data file
    data_file = "data/labeled_reviews.csv"
    
    if not os.path.exists(data_file):
        print(f"Data file not found: {data_file}")
        print("Please create a CSV file with labeled review data")
        print("Required columns: user_verified, user_label_verified, account_age_days,")
        print("total_orders, orders_with_restaurant, rating, comment_length, has_comment,")
        print("sentiment_score, time_since_order, is_fake")
        return
    
    # Load data
    print("Loading data...")
    df = load_data(data_file)
    
    # Prepare features
    print("Preparing features...")
    X, y = prepare_features(df)
    
    # Split data
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.15, random_state=42, stratify=y
    )
    
    # Scale features
    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)
    
    # Train models
    rf, gb = train_model(X_train_scaled, y_train)
    
    # Evaluate models
    rf_results = evaluate_model(rf, X_test_scaled, y_test, "Random Forest")
    gb_results = evaluate_model(gb, X_test_scaled, y_test, "Gradient Boosting")
    
    # Choose best model based on ROC-AUC
    if rf_results['roc_auc'] > gb_results['roc_auc']:
        best_model = rf
        print("\nSelected Random Forest as best model")
    else:
        best_model = gb
        print("\nSelected Gradient Boosting as best model")
    
    # Save model and scaler
    model_dir = "models"
    os.makedirs(model_dir, exist_ok=True)
    
    model_path = os.path.join(model_dir, "fake_review_detector.pkl")
    scaler_path = os.path.join(model_dir, "scaler.pkl")
    
    with open(model_path, 'wb') as f:
        pickle.dump(best_model, f)
    
    with open(scaler_path, 'wb') as f:
        pickle.dump(scaler, f)
    
    print(f"\nModel saved to {model_path}")
    print(f"Scaler saved to {scaler_path}")
    
    # Cross-validation
    print("\nPerforming cross-validation...")
    cv_scores = cross_val_score(best_model, X_train_scaled, y_train, cv=5, scoring='roc_auc')
    print(f"Cross-validation ROC-AUC: {cv_scores.mean():.4f} (+/- {cv_scores.std() * 2:.4f})")

if __name__ == "__main__":
    main()
