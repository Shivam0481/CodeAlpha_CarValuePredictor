from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime

class PredictionRequest(BaseModel):
    brand: str
    model: str
    year: int
    fuel_type: str
    transmission: str
    mileage: float
    horsepower: Optional[float] = None
    engine_capacity: Optional[float] = None
    previous_owners: Optional[int] = 0
    vehicle_condition: Optional[str] = "Good"
    insurance_status: Optional[str] = "Active"
    city: Optional[str] = "Unknown"

class PredictionResponse(BaseModel):
    predicted_price: float
    currency: str = "INR"
    confidence: float
    market_range: dict

class PredictionHistory(BaseModel):
    id: int
    brand: str
    model: str
    year: int
    fuel_type: str
    transmission: str
    mileage: float
    predicted_price: float
    created_at: datetime

    class Config:
        from_attributes = True

class AnalyticsData(BaseModel):
    total_predictions: int
    average_price: float
    most_predicted_brand: str
    recent_trend: list[dict]
