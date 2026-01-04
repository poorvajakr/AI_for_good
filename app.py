from flask import Flask, request, jsonify
from flask_cors import CORS
import tensorflow as tf
import numpy as np
from PIL import Image
import snowflake.connector
import datetime
import io

app = Flask(__name__)
CORS(app)

# -----------------------------
# LOAD MODEL
# -----------------------------
print("🔄 Loading model...")
model = tf.keras.models.load_model("model/building_defect_detector.h5")
print("✅ Model loaded successfully")

IMG_SIZE = 224
CLASS_NAMES = ["crack", "damp_wall", "loose_wire"]

def calculate_risk(conf):
    if conf >= 80:
        return "High"
    elif conf >= 50:
        return "Medium"
    return "Low"

# -----------------------------
# SNOWFLAKE CONNECTION
# -----------------------------
print("🔄 Connecting to Snowflake...")
conn = snowflake.connector.connect(
    user="",
    password="",   # ⚠️ move to ENV in production
    account="",
    warehouse="",
    database="",
    schema="",
    autocommit=True
)
cursor = conn.cursor()
print("✅ Snowflake connected")

@app.route("/predict", methods=["POST"])
def predict():
    try:
        if "image" not in request.files:
            return jsonify({"error": "Image not provided"}), 400

        file = request.files["image"]

        img = Image.open(io.BytesIO(file.read())).convert("RGB")
        img = img.resize((IMG_SIZE, IMG_SIZE))
        img = np.array(img, dtype=np.float32) / 255.0
        img = np.expand_dims(img, axis=0)

        preds = model.predict(img, verbose=0)[0]
        idx = int(np.argmax(preds))

        confidence = round(float(preds[idx]) * 100, 2)
        defect = CLASS_NAMES[idx]
        risk = calculate_risk(confidence)

        cursor.execute(
            """
            INSERT INTO defect_detection_results
            (image_name, defect, confidence, risk, uploaded_time)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (
                file.filename,
                defect,
                confidence,
                risk,
                datetime.datetime.utcnow()
            )
        )

        return jsonify({
            "defect": defect,
            "confidence": confidence,
            "risk": risk
        })

    except Exception as e:
        return jsonify({"error": str(e)}), 500

# -----------------------------
# RUN SERVER
# -----------------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
