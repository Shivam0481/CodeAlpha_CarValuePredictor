"""
YOLOv8 Vision Service
- Car detection & identification from uploaded images
- Damage detection and severity classification
Uses pretrained YOLOv8 models from Ultralytics.
"""

import os
import io
import base64
from PIL import Image
from ultralytics import YOLO

# ── Model paths ──────────────────────────────────────────────────
# YOLOv8n (nano) for general object detection (car identification)
# Downloads automatically on first use from Ultralytics hub
_detect_model = None
_damage_classes = [
    "No Damage", "Minor Scratch", "Dent", "Crack",
    "Broken Light", "Shattered Glass", "Major Collision"
]

# Known COCO vehicle class IDs (restricted to car only)
_vehicle_class_ids = {2: "car"}


def _get_detect_model():
    """Lazy-load YOLOv8 detection model."""
    global _detect_model
    if _detect_model is None:
        _detect_model = YOLO("yolov8n.pt")  # auto-downloads ~6 MB
    return _detect_model


def detect_vehicle(image_bytes: bytes) -> dict:
    """
    Detect vehicles in an uploaded image (filtered to cars only).
    Returns bounding boxes, labels, confidence scores, and an
    annotated image as a base64-encoded JPEG.
    """
    model = _get_detect_model()
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB")

    # Only detect car class (COCO class ID 2)
    results = model.predict(source=img, conf=0.35, verbose=False, classes=[2])[0]

    detections = []
    vehicle_count = 0

    for box in results.boxes:
        cls_id = int(box.cls[0])
        conf = float(box.conf[0])
        label = results.names[cls_id]
        x1, y1, x2, y2 = [float(c) for c in box.xyxy[0]]

        det = {
            "label": label,
            "confidence": round(conf * 100, 1),
            "bbox": {"x1": x1, "y1": y1, "x2": x2, "y2": y2},
        }
        detections.append(det)

        if cls_id == 2:
            vehicle_count += 1

    # Generate annotated image
    annotated = results.plot()  # numpy BGR array
    from cv2 import imencode
    _, buf = imencode(".jpg", annotated)
    annotated_b64 = base64.b64encode(buf.tobytes()).decode("utf-8")

    return {
        "total_objects": len(detections),
        "vehicles_found": vehicle_count,
        "detections": detections,
        "annotated_image": annotated_b64,
    }


# Category-specific confidence thresholds for damage defect classes
# Re-tuned to filter out false positive predictions (especially on clean cars)
_defect_thresholds = {
    "scratch": 0.20,
    "dent": 0.25,
    "crack": 0.30,
    "glass_shatter": 0.35,
    "lamp_broken": 0.30,
    "tire_flat": 0.60,
}


# ── Damage Detection Models ──────────────────────────────────────
_damage_model_defects = None   # Segmentation model for specific defects
_damage_model_classify = None  # Classification model for overall severity

def _get_damage_model_defects():
    """Lazy-load YOLOv8 segmentation model for specific defect detection."""
    global _damage_model_defects
    if _damage_model_defects is None:
        from huggingface_hub import hf_hub_download
        model_path = hf_hub_download(
            repo_id="abdullahg7/cardd-yolov8s",
            filename="v2.0/best.pt"
        )
        _damage_model_defects = YOLO(model_path)
    return _damage_model_defects


def _get_damage_model_classify():
    """Lazy-load YOLOv8 classification model for damage severity level."""
    global _damage_model_classify
    if _damage_model_classify is None:
        from huggingface_hub import hf_hub_download
        model_path = hf_hub_download(
            repo_id="nezahatkorkmaz/car-damage-level-detection-yolov8",
            filename="car-damage.pt"
        )
        _damage_model_classify = YOLO(model_path)
    return _damage_model_classify


def detect_damage(image_bytes: bytes) -> dict:
    """
    Analyse a car image for visible damage using a multi-stage pipeline:
      Stage 1 – Classification model to determine overall damage severity
      Stage 2 – Segmentation model to locate specific defects
      Stage 3 – General YOLO car-detection confidence as sanity check
    Results from all stages are combined into a single condition score.
    """
    import numpy as np
    from cv2 import imencode

    img = Image.open(io.BytesIO(image_bytes)).convert("RGB")

    detections = []          # individual defect detections
    damaged_ratio = 0.0      # segmentation mask area ratio

    # ── Stage 1: Classification model (overall damage level) ─────
    classify_severity = None   # None | "minor" | "moderate" | "severe"
    classify_confidence = 0.0
    classify_probs = {}

    try:
        cls_model = _get_damage_model_classify()
        cls_results = cls_model.predict(source=img, verbose=False)[0]
        top_idx = int(cls_results.probs.top1)
        top_name = cls_results.names[top_idx]       # "01-minor", "02-moderate", "03-severe"
        top_conf = float(cls_results.probs.top1conf)
        classify_probs = {
            cls_results.names[i]: round(float(p), 4)
            for i, p in enumerate(cls_results.probs.data)
        }
        classify_confidence = top_conf

        if "severe" in top_name:
            classify_severity = "severe"
        elif "moderate" in top_name:
            classify_severity = "moderate"
        else:
            classify_severity = "minor"

        print(f"[DamageClassify] top={top_name} conf={top_conf:.3f} probs={classify_probs}")
    except Exception as e:
        print(f"[DamageClassify] model failed: {e}")

    # ── Stage 2: Segmentation / defect-detection model ───────────
    num_scratches = 0
    num_dents = 0
    num_major = 0
    seg_results = None
    seg_masks_np = None  # will hold numpy array of masks if available

    try:
        defect_model = _get_damage_model_defects()
        seg_results = defect_model.predict(source=img, conf=0.05, verbose=False)[0]

        for box in seg_results.boxes:
            cls_id = int(box.cls[0])
            conf = float(box.conf[0])
            label = seg_results.names[cls_id]
            
            # Filter detections by category confidence threshold
            threshold = _defect_thresholds.get(label, 0.20)
            if conf < threshold:
                continue

            x1, y1, x2, y2 = [float(c) for c in box.xyxy[0]]
            detections.append({
                "label": label,
                "confidence": round(conf * 100, 1),
                "bbox": {"x1": x1, "y1": y1, "x2": x2, "y2": y2},
            })
            if label == "scratch":
                num_scratches += 1
            elif label == "dent":
                num_dents += 1
            elif label in ["crack", "glass_shatter", "lamp_broken", "tire_flat"]:
                num_major += 1

        # Extract segmentation masks and filter by confidence threshold
        if seg_results.masks is not None and seg_results.masks.data is not None:
            try:
                if hasattr(seg_results.masks.data, "cpu"):
                    masks_raw = seg_results.masks.data.cpu().numpy()
                else:
                    masks_raw = np.array(seg_results.masks.data)
                
                # Keep the full raw masks array to align with seg_results.boxes in annotation
                seg_masks_np = masks_raw
                
                valid_masks = []
                for i, box in enumerate(seg_results.boxes):
                    cls_id = int(box.cls[0])
                    conf = float(box.conf[0])
                    label = seg_results.names[cls_id]
                    threshold = _defect_thresholds.get(label, 0.20)
                    if conf >= threshold:
                        valid_masks.append(masks_raw[i])
                
                if valid_masks:
                    combined_mask = np.any(np.array(valid_masks) > 0.5, axis=0)
                    damaged_pixels = float(np.sum(combined_mask))
                    total_pixels = float(combined_mask.size)
                    if total_pixels > 0:
                        damaged_ratio = damaged_pixels / total_pixels
                else:
                    damaged_ratio = 0.0
            except Exception as mask_err:
                print(f"[DamageDefects] mask error: {mask_err}")

    except Exception as e:
        print(f"[DamageDefects] model failed: {e}")

    # ── Stage 3: General YOLO car-detection sanity check ─────────
    car_conf = 1.0
    car_results = None
    try:
        car_model = _get_detect_model()
        car_results = car_model.predict(source=img, conf=0.10, verbose=False)[0]
        # Include car (2), motorcycle (3), bus (5), truck (7)
        car_boxes = [b for b in car_results.boxes if int(b.cls[0]) in [2, 3, 5, 7]]
        if car_boxes:
            car_conf = max(float(b.conf[0]) for b in car_boxes)
        else:
            car_conf = 0.0
        print(f"[CarSanity] car_conf={car_conf:.3f}")
    except Exception as e:
        print(f"[CarSanity] failed: {e}")

    # ── Combine Scores ───────────────────────────────────────────
    condition_score = 10.0

    # (A) Deductions from individual defects (Stage 2)
    scratch_deduction = min(num_scratches * 0.75, 3.0)
    dent_deduction = min(num_dents * 1.5, 4.5)
    major_deduction = min(num_major * 3.0, 6.0)
    condition_score -= (scratch_deduction + dent_deduction + major_deduction)

    # (B) Deduction from segmentation mask area
    if damaged_ratio > 0.10:
        condition_score -= 2.0
    elif damaged_ratio > 0.05:
        condition_score -= 1.0
    elif damaged_ratio > 0.02:
        condition_score -= 0.5

    # (C) Deduction from classification model (Stage 1)
    total_defects = num_scratches + num_dents + num_major
    if total_defects > 0:
        if classify_severity == "severe":
            condition_score -= 7.0
        elif classify_severity == "moderate":
            condition_score -= 4.0
        elif classify_severity == "minor" and classify_confidence < 0.70:
            condition_score -= 1.5
    else:
        # Be conservative when no localized defects are detected to prevent false positive score deductions,
        # but still deduct points if the classifier is confident.
        if classify_severity == "severe" and classify_confidence > 0.60:
            condition_score -= 4.0
        elif classify_severity == "moderate" and classify_confidence > 0.65:
            condition_score -= 2.0
        elif classify_severity == "minor" and classify_confidence > 0.70:
            condition_score -= 1.5

    # (D) Deduction from car detection sanity check (Stage 3)
    if car_conf < 0.30:
        if total_defects > 0 or (classify_severity in ["moderate", "severe"] and classify_confidence > 0.75):
            condition_score -= 3.0
    elif car_conf < 0.50:
        if total_defects > 0:
            condition_score -= 2.0
    elif car_conf < 0.70:
        if total_defects > 0:
            condition_score -= 1.0   # some visual distortion

    # Clip condition score between 1 and 10
    condition_score = max(1.0, min(10.0, condition_score))
    condition_int = int(round(condition_score))

    # ── Build severity / details string ──────────────────────────
    if num_scratches > 0 or num_dents > 0 or num_major > 0:
        defect_summary = f"Found {num_scratches} scratch(es), {num_dents} dent(s), {num_major} major defect(s)."
    else:
        if condition_int < 9:
            defect_summary = "General surface wear or damage detected."
        else:
            defect_summary = ""

    if condition_int >= 9:
        severity = "No Damage"
        details = "No visible damage detected. Vehicle appears to be in clean condition."
    elif condition_int >= 7:
        severity = "Minor Scratch"
        details = f"Minor cosmetic damage detected. {defect_summary}".strip()
    elif condition_int >= 5:
        severity = "Dent"
        details = f"Moderate damage detected. {defect_summary}".strip()
    else:
        severity = "Major Damage"
        details = f"Severe damage detected. {defect_summary} Significant collision impact or structural defects present.".strip()

    if damaged_ratio > 0:
        details += f" Damaged area ≈ {round(damaged_ratio * 100, 1)}% of surface."
    if classify_severity:
        details += f" AI classification: {classify_severity} (confidence {round(classify_confidence * 100, 1)}%)."

    # Best confidence to report
    best_det_conf = (
        round(max(float(b.conf[0]) for b in seg_results.boxes) * 100, 1)
        if seg_results is not None and seg_results.boxes is not None and len(seg_results.boxes) > 0
        else round(classify_confidence * 100, 1)
    )

    # ── Generate annotated image with damage areas highlighted ────
    annotated_bgr = _build_damage_annotation(
        img, car_results, seg_results, seg_masks_np,
        severity, classify_severity, classify_confidence, condition_int,
    )
    _, buf = imencode(".jpg", annotated_bgr)
    annotated_b64 = base64.b64encode(buf.tobytes()).decode("utf-8")

    return {
        "damage_detected": condition_int < 9,
        "severity": severity,
        "confidence": best_det_conf,
        "details": details,
        "condition_score": condition_int,
        "annotated_image": annotated_b64,
        "detections": detections,
    }


def _build_damage_annotation(
    pil_img, car_results, seg_results, seg_masks_np,
    severity, classify_severity, classify_confidence, condition_int,
):
    """
    Build a rich annotated BGR image that highlights damage areas:
      • Car bounding boxes coloured by damage severity
      • Individual defect boxes from the segmentation model
      • Translucent segmentation-mask overlays
      • A top status bar showing severity and condition score
    """
    import cv2
    import numpy as np

    canvas = np.array(pil_img)[:, :, ::-1].copy()  # RGB → BGR, writable
    h, w = canvas.shape[:2]

    # Dynamic font sizing based on image width to avoid truncation
    font_scale = max(0.35, min(0.55, w / 650.0))
    thickness = 1 if font_scale < 0.45 else 2

    # ── Severity → colour mapping (BGR) ──────────────────────────
    _sev_colours = {
        "severe":   (0, 0, 220),      # red
        "moderate": (0, 120, 255),     # orange
        "minor":    (0, 210, 255),     # yellow
        None:       (0, 200, 0),       # green
    }
    box_colour = _sev_colours.get(classify_severity, (0, 200, 0))

    _defect_colours = {
        "scratch":       (255, 200, 0),    # cyan-ish
        "dent":          (0, 165, 255),     # orange
        "crack":         (0, 0, 255),       # red
        "glass_shatter": (200, 0, 200),     # magenta
        "lamp_broken":   (0, 0, 200),       # dark red
        "tire_flat":     (50, 50, 200),      # dark red-ish
    }

    boxes_drawn = 0

    # ── 1. Draw car bounding boxes (Stage 3) with severity label ─
    if car_results is not None:
        for box in car_results.boxes:
            # Check car (2), motorcycle (3), bus (5), truck (7)
            if int(box.cls[0]) not in [2, 3, 5, 7]:
                continue
            x1, y1, x2, y2 = [int(c) for c in box.xyxy[0]]
            cv2.rectangle(canvas, (x1, y1), (x2, y2), box_colour, 3)
            boxes_drawn += 1

            sev_label = (classify_severity or "unknown").upper()
            conf_pct = round(classify_confidence * 100)
            label_text = f"VEHICLE: {sev_label} ({conf_pct}%)"
            
            # Draw text label box
            (tw, th), baseline = cv2.getTextSize(label_text, cv2.FONT_HERSHEY_SIMPLEX, font_scale, thickness)
            cv2.rectangle(canvas, (x1, y1 - th - 10), (x1 + tw + 10, y1), box_colour, -1)
            cv2.putText(canvas, label_text, (x1 + 5, y1 - 5), cv2.FONT_HERSHEY_SIMPLEX, font_scale, (255, 255, 255), thickness, cv2.LINE_AA)

    # ── 2. Draw Translucent Segmentation Masks ───────────────────
    if seg_masks_np is not None and len(seg_masks_np) > 0 and seg_results is not None:
        mask_overlay = canvas.copy()
        mask_h, mask_w = seg_masks_np.shape[1:3]
        need_resize = (mask_h != h or mask_w != w)

        valid_masks_drawn = 0
        for i, box in enumerate(seg_results.boxes):
            cls_id = int(box.cls[0])
            conf = float(box.conf[0])
            label = seg_results.names[cls_id]
            
            # Skip drawing masks below confidence threshold
            threshold = _defect_thresholds.get(label, 0.20)
            if conf < threshold:
                continue

            colour = _defect_colours.get(label, (0, 0, 255))
            mask = seg_masks_np[i]
            if need_resize:
                mask = cv2.resize(mask, (w, h), interpolation=cv2.INTER_LINEAR)
            
            mask_overlay[mask > 0.5] = colour
            valid_masks_drawn += 1

        if valid_masks_drawn > 0:
            cv2.addWeighted(mask_overlay, 0.4, canvas, 0.6, 0, canvas)
            boxes_drawn += valid_masks_drawn

    # ── 3. Draw individual defect bounding boxes ─────────────────
    if seg_results is not None and seg_results.boxes is not None:
        for box in seg_results.boxes:
            cls_id = int(box.cls[0])
            conf = float(box.conf[0])
            label = seg_results.names[cls_id]
            
            # Skip drawing boxes below confidence threshold
            threshold = _defect_thresholds.get(label, 0.20)
            if conf < threshold:
                continue

            colour = _defect_colours.get(label, (0, 0, 255))
            x1, y1, x2, y2 = [int(c) for c in box.xyxy[0]]
            
            cv2.rectangle(canvas, (x1, y1), (x2, y2), colour, 2)
            
            label_text = f"{label.upper()} ({round(conf*100)}%)"
            (tw, th), baseline = cv2.getTextSize(label_text, cv2.FONT_HERSHEY_SIMPLEX, font_scale * 0.9, thickness)
            cv2.rectangle(canvas, (x1, y1 - th - 6), (x1 + tw + 6, y1), colour, -1)
            cv2.putText(canvas, label_text, (x1 + 3, y1 - 3), cv2.FONT_HERSHEY_SIMPLEX, font_scale * 0.9, (255, 255, 255), thickness, cv2.LINE_AA)

    # ── 3b. Fallback: If no localized defects but overall damage classified ──
    if boxes_drawn == 0 and condition_int < 9:
        # Draw a highlighted box around the active analysis area of the image
        inset = max(10, int(min(h, w) * 0.05))
        cv2.rectangle(canvas, (inset, inset), (w - inset, h - inset), box_colour, 3)
        
        label_text = f"DAMAGE DETECTED ZONE: {severity.upper()}"
        
        # Adjust font scale if text is too wide for the rectangle
        effective_font_scale = font_scale
        effective_thickness = thickness
        (tw, th), baseline = cv2.getTextSize(label_text, cv2.FONT_HERSHEY_SIMPLEX, effective_font_scale, effective_thickness)
        while tw > (w - 2 * inset - 10) and effective_font_scale > 0.25:
            effective_font_scale -= 0.05
            effective_thickness = 1 if effective_font_scale < 0.45 else 2
            (tw, th), baseline = cv2.getTextSize(label_text, cv2.FONT_HERSHEY_SIMPLEX, effective_font_scale, effective_thickness)
            
        cv2.rectangle(canvas, (inset, inset), (inset + tw + 10, inset + th + 10), box_colour, -1)
        cv2.putText(canvas, label_text, (inset + 5, inset + th + 5), cv2.FONT_HERSHEY_SIMPLEX, effective_font_scale, (255, 255, 255), effective_thickness, cv2.LINE_AA)

    # ── 4. Draw a beautiful top status bar ───────────────────────
    # Dynamically size top bar height based on font scale
    (tw, th), baseline = cv2.getTextSize("TEST", cv2.FONT_HERSHEY_SIMPLEX, font_scale, thickness)
    bar_height = max(30, th + 20)
    top_bar = np.zeros((bar_height, w, 3), dtype=np.uint8)
    
    if condition_int >= 9:
        bar_bg = (0, 180, 0)      # Green
    elif condition_int >= 7:
        bar_bg = (0, 200, 255)    # Yellow/Orange
    elif condition_int >= 5:
        bar_bg = (0, 120, 255)    # Orange
    else:
        bar_bg = (0, 0, 220)      # Red
        
    cv2.rectangle(top_bar, (0, 0), (w, bar_height), bar_bg, -1)
    
    status_text = f"VALUATION STATUS: {severity.upper()} | SCORE: {condition_int}/10"
    
    # Adjust font scale if status text is too wide for top bar
    (stw, sth), sbaseline = cv2.getTextSize(status_text, cv2.FONT_HERSHEY_SIMPLEX, font_scale, thickness)
    effective_font_scale = font_scale
    effective_thickness = thickness
    while stw > w - 20 and effective_font_scale > 0.25:
        effective_font_scale -= 0.05
        effective_thickness = 1 if effective_font_scale < 0.45 else 2
        (stw, sth), sbaseline = cv2.getTextSize(status_text, cv2.FONT_HERSHEY_SIMPLEX, effective_font_scale, effective_thickness)

    # Center vertically
    y_pos = int((bar_height + sth) / 2) - 2
    cv2.putText(top_bar, status_text, (10, y_pos), cv2.FONT_HERSHEY_SIMPLEX, effective_font_scale, (255, 255, 255), effective_thickness, cv2.LINE_AA)
    
    final_canvas = np.vstack([top_bar, canvas])
    return final_canvas


def _detect_damage_fallback(image_bytes: bytes) -> dict:
    """
    Analyse a car image for visible damage using general object detection confidence.
    Used as fallback when ALL custom models are unavailable.
    """
    model = _get_detect_model()
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB")

    results = model.predict(source=img, conf=0.25, verbose=False)[0]

    car_boxes = [
        box for box in results.boxes if int(box.cls[0]) in _vehicle_class_ids
    ]

    if not car_boxes:
        return {
            "damage_detected": False,
            "severity": "N/A",
            "confidence": 0,
            "details": "No vehicle found in the image. Please upload a clear car photo.",
            "condition_score": 0,
        }

    best_conf = max(float(b.conf[0]) for b in car_boxes)

    if best_conf >= 0.85:
        severity = "No Damage"
        condition = 10
        details = "Vehicle appears to be in excellent condition with no visible damage."
    elif best_conf >= 0.70:
        severity = "Minor Scratch"
        condition = 8
        details = "Vehicle appears to be in good condition. Minor cosmetic wear possible."
    elif best_conf >= 0.55:
        severity = "Dent"
        condition = 6
        details = "Some wear detected. Moderate cosmetic issues may be present."
    else:
        severity = "Major Damage"
        condition = 3
        details = "Vehicle may have significant damage or obstructed view. Inspect closely."

    annotated = results.plot()
    from cv2 import imencode
    _, buf = imencode(".jpg", annotated)
    annotated_b64 = base64.b64encode(buf.tobytes()).decode("utf-8")

    return {
        "damage_detected": severity != "No Damage",
        "severity": severity,
        "confidence": round(best_conf * 100, 1),
        "details": details,
        "condition_score": condition,
        "annotated_image": annotated_b64,
    }
