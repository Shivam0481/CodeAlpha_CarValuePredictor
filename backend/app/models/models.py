from sqlalchemy import Column, Integer, String, Float, DateTime
from datetime import datetime
from ..database.database import Base

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(255))
    email = Column(String(255), unique=True, index=True)
    password_hash = Column(String(255))
    created_at = Column(DateTime, default=datetime.utcnow)

class Prediction(Base):
    __tablename__ = "predictions"
    id = Column(Integer, primary_key=True, index=True)
    brand = Column(String(100))
    model = Column(String(100))
    year = Column(Integer)
    fuel_type = Column(String(50))
    transmission = Column(String(50))
    mileage = Column(Float)
    horsepower = Column(Float, nullable=True)
    predicted_price = Column(Float)
    created_at = Column(DateTime, default=datetime.utcnow)

class Analytics(Base):
    __tablename__ = "analytics"
    id = Column(Integer, primary_key=True, index=True)
    metric_name = Column(String(100))
    metric_value = Column(Float)
    created_at = Column(DateTime, default=datetime.utcnow)
