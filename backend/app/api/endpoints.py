from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List, Optional

from ..schemas import schemas
from ..models import models
from ..database.database import get_db
from ..services.ml_service import predict_price
from ..services.vision_service import detect_vehicle, detect_damage

router = APIRouter()

@router.post("/predict", response_model=schemas.PredictionResponse)
def create_prediction(request: schemas.PredictionRequest, db: Session = Depends(get_db)):
    try:
        # Perform inference
        result = predict_price(request)
        
        # Save to database
        db_prediction = models.Prediction(
            brand=request.brand,
            model=request.model,
            year=request.year,
            fuel_type=request.fuel_type,
            transmission=request.transmission,
            mileage=request.mileage,
            horsepower=request.horsepower,
            predicted_price=result['predicted_price']
        )
        db.add(db_prediction)
        
        # Update analytics (Total predictions)
        # Simply we can calculate dynamically but let's just log it if needed,
        # or we just fetch dynamically in analytics endpoint
        
        db.commit()
        db.refresh(db_prediction)
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/history", response_model=List[schemas.PredictionHistory])
def get_history(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    predictions = db.query(models.Prediction).order_by(models.Prediction.created_at.desc()).offset(skip).limit(limit).all()
    return predictions

@router.get("/history/{id}", response_model=schemas.PredictionHistory)
def get_prediction(id: int, db: Session = Depends(get_db)):
    prediction = db.query(models.Prediction).filter(models.Prediction.id == id).first()
    if not prediction:
        raise HTTPException(status_code=404, detail="Prediction not found")
    return prediction

@router.delete("/history/{id}")
def delete_prediction(id: int, db: Session = Depends(get_db)):
    prediction = db.query(models.Prediction).filter(models.Prediction.id == id).first()
    if not prediction:
        raise HTTPException(status_code=404, detail="Prediction not found")
    db.delete(prediction)
    db.commit()
    return {"message": "Prediction deleted successfully"}

@router.get("/analytics", response_model=schemas.AnalyticsData)
def get_analytics(db: Session = Depends(get_db)):
    total_predictions = db.query(models.Prediction).count()
    
    avg_price_query = db.query(func.avg(models.Prediction.predicted_price)).scalar()
    average_price = avg_price_query if avg_price_query else 0.0
    
    # Most predicted brand
    most_predicted = db.query(models.Prediction.brand, func.count(models.Prediction.brand).label('count')) \
                       .group_by(models.Prediction.brand).order_by(func.count(models.Prediction.brand).desc()).first()
                       
    most_predicted_brand = most_predicted.brand if most_predicted else "N/A"
    
    # Recent trend (last 5 predictions)
    recent = db.query(models.Prediction).order_by(models.Prediction.created_at.desc()).limit(5).all()
    recent_trend = [{"brand": p.brand, "model": p.model, "price": p.predicted_price} for p in recent]
    
    return {
        "total_predictions": total_predictions,
        "average_price": average_price,
        "most_predicted_brand": most_predicted_brand,
        "recent_trend": recent_trend
    }

@router.get("/health")
def health_check():
    return {"status": "ok"}

# ── YOLOv8 Vision Endpoints ──────────────────────────────────────

@router.post("/detect-vehicle")
async def detect_vehicle_endpoint(
    file: UploadFile = File(...),
    model: Optional[str] = Form(None),
    year: Optional[int] = Form(None),
    mileage: Optional[float] = Form(None),
    fuel_type: Optional[str] = Form("Petrol"),
    transmission: Optional[str] = Form("Manual"),
    db: Session = Depends(get_db)
):
    """Upload a car image → YOLOv8 detects vehicles, optionally adjusts valuation based on condition."""
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="Uploaded file must be an image.")
    try:
        image_bytes = await file.read()
        result = detect_vehicle(image_bytes)
        
        # Calculate condition score based on vehicle detection confidence
        best_conf = 0.0
        if result.get("detections"):
            confs = [d["confidence"] / 100.0 for d in result["detections"] if d["label"] in ["car", "bus", "truck"]]
            if confs:
                best_conf = max(confs)
        
        if best_conf >= 0.85:
            condition = 10
        elif best_conf >= 0.70:
            condition = 8
        elif best_conf >= 0.55:
            condition = 6
        elif best_conf > 0:
            condition = 3
        else:
            condition = 0
            
        if model and year and mileage:
            from ..schemas.schemas import PredictionRequest
            req = PredictionRequest(
                brand=model,
                model=model,
                year=year,
                fuel_type=fuel_type,
                transmission=transmission,
                mileage=mileage
            )
            price_res = predict_price(req)
            base_price = price_res["predicted_price"]
            
            discount_mapping = {
                10: 1.0,
                9: 0.96,
                8: 0.92,
                7: 0.86,
                6: 0.80,
                5: 0.70,
                4: 0.60,
                3: 0.50,
                2: 0.40,
                1: 0.30,
                0: 0.20
            }
            discount_factor = discount_mapping.get(condition, 0.30)
            adjusted_price = base_price * discount_factor
            
            if condition >= 9:
                condition_label = "Excellent"
            elif condition >= 7:
                condition_label = "Good"
            elif condition >= 5:
                condition_label = "Fair"
            else:
                condition_label = "Poor"
                
            result["valuation"] = {
                "base_price": base_price,
                "adjusted_price": adjusted_price,
                "condition_score": condition,
                "condition_label": condition_label,
                "discount_applied_percent": round((1.0 - discount_factor) * 100)
            }
            
            # Save to database
            try:
                db_prediction = models.Prediction(
                    brand=model,
                    model=model,
                    year=year,
                    fuel_type=fuel_type,
                    transmission=transmission,
                    mileage=mileage,
                    predicted_price=adjusted_price
                )
                db.add(db_prediction)
                db.commit()
            except Exception as db_err:
                print(f"[Database] failed to save detect-vehicle prediction: {db_err}")
            
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/detect-damage")
async def detect_damage_endpoint(
    file: UploadFile = File(...),
    model: Optional[str] = Form(None),
    year: Optional[int] = Form(None),
    mileage: Optional[float] = Form(None),
    fuel_type: Optional[str] = Form("Petrol"),
    transmission: Optional[str] = Form("Manual"),
    db: Session = Depends(get_db)
):
    """Upload a car image → YOLOv8 analyses damage and optionally adjusts valuation."""
    if not file.content_type or not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="Uploaded file must be an image.")
    try:
        image_bytes = await file.read()
        result = detect_damage(image_bytes)
        
        condition = result.get("condition_score", 0)
        
        if model and year and mileage:
            from ..schemas.schemas import PredictionRequest
            req = PredictionRequest(
                brand=model,
                model=model,
                year=year,
                fuel_type=fuel_type,
                transmission=transmission,
                mileage=mileage
            )
            price_res = predict_price(req)
            base_price = price_res["predicted_price"]
            
            discount_mapping = {
                10: 1.0,
                9: 0.96,
                8: 0.92,
                7: 0.86,
                6: 0.80,
                5: 0.70,
                4: 0.60,
                3: 0.50,
                2: 0.40,
                1: 0.30,
                0: 0.20
            }
            discount_factor = discount_mapping.get(condition, 0.30)
            adjusted_price = base_price * discount_factor
            
            if condition >= 9:
                condition_label = "Excellent"
            elif condition >= 7:
                condition_label = "Good"
            elif condition >= 5:
                condition_label = "Fair"
            else:
                condition_label = "Poor"
                
            result["valuation"] = {
                "base_price": base_price,
                "adjusted_price": adjusted_price,
                "condition_score": condition,
                "condition_label": condition_label,
                "discount_applied_percent": round((1.0 - discount_factor) * 100)
            }
            
            # Save to database
            try:
                db_prediction = models.Prediction(
                    brand=model,
                    model=model,
                    year=year,
                    fuel_type=fuel_type,
                    transmission=transmission,
                    mileage=mileage,
                    predicted_price=adjusted_price
                )
                db.add(db_prediction)
                db.commit()
            except Exception as db_err:
                print(f"[Database] failed to save detect-damage prediction: {db_err}")
            
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
