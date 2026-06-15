import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.ensemble import GradientBoostingRegressor
from sklearn.preprocessing import StandardScaler, OneHotEncoder
from sklearn.pipeline import Pipeline
from sklearn.compose import ColumnTransformer
import joblib
import os

# Load dataset
df = pd.read_csv("car data.csv")

# Create a mapping of Car_Name to its average Present_Price in the dataset
car_present_prices = df.groupby('Car_Name')['Present_Price'].mean().to_dict()
df['Mapped_Present_Price'] = df['Car_Name'].map(car_present_prices)

# We want to predict Selling_Price
X = df.drop(['Selling_Price', 'Present_Price'], axis=1) # Dropping Selling_Price and actual Present_Price
y = df['Selling_Price']

# Define categorical and numerical features
categorical_features = ['Car_Name', 'Fuel_Type', 'Selling_type', 'Transmission']
numeric_features = ['Year', 'Driven_kms', 'Owner', 'Mapped_Present_Price']

# Create preprocessor
preprocessor = ColumnTransformer(
    transformers=[
        ('num', StandardScaler(), numeric_features),
        ('cat', OneHotEncoder(handle_unknown='ignore'), categorical_features)
    ])

# Create a pipeline with preprocessor and model
pipeline = Pipeline(steps=[
    ('preprocessor', preprocessor),
    ('model', GradientBoostingRegressor(n_estimators=100, random_state=42))
])

# Split the data for evaluation
X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)

# Train evaluation model
eval_pipeline = Pipeline(steps=[
    ('preprocessor', preprocessor),
    ('model', GradientBoostingRegressor(n_estimators=100, random_state=42))
])
eval_pipeline.fit(X_train, y_train)

# Evaluate (just to see if it works)
score = eval_pipeline.score(X_test, y_test)
print(f"Model R^2 Score (on 20% test split): {score}")

# Train the final pipeline on the full dataset for deployment
pipeline.fit(X, y)

# Save the pipeline
os.makedirs("backend/trained_model", exist_ok=True)
joblib.dump(pipeline, "backend/trained_model/model.pkl")

# Save a dummy encoder or metadata if needed (pipeline handles everything, but we can save feature names)
metadata = {
    "categorical_features": categorical_features,
    "numeric_features": numeric_features,
    "expected_columns": list(X.columns),
    "car_present_prices": car_present_prices
}
joblib.dump(metadata, "backend/trained_model/encoder.pkl") # Use this as metadata store

print("Model and metadata saved successfully in backend/trained_model/")
