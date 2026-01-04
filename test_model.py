import tensorflow as tf
import cv2
import numpy as np
import os

# ---------------- CONFIG ----------------
MODEL_PATH = "model/building_defect_detector.h5"
TEST_DIR = "test"   # test/crack , test/damp_wall , test/loose_wire
IMG_SIZE = 224

CLASS_NAMES = ["crack", "damp_wall", "loose_wire"]
# ----------------------------------------

# Load model
model = tf.keras.models.load_model(MODEL_PATH)
print("✅ Model loaded")

print("\n🔍 Testing images...\n")

# Loop through all test folders
for class_folder in os.listdir(TEST_DIR):
    folder_path = os.path.join(TEST_DIR, class_folder)

    if not os.path.isdir(folder_path):
        continue

    print(f"📂 Folder: {class_folder}")

    for img_name in os.listdir(folder_path):
        img_path = os.path.join(folder_path, img_name)

        img = cv2.imread(img_path)
        if img is None:
            print(f"❌ Could not read {img_name}")
            continue

        img = cv2.resize(img, (IMG_SIZE, IMG_SIZE))
        img = img / 255.0
        img = np.expand_dims(img, axis=0)

        preds = model.predict(img, verbose=0)[0]
        idx = np.argmax(preds)

        predicted_class = CLASS_NAMES[idx]
        confidence = round(float(preds[idx]) * 100, 2)

        print(f"🖼 {img_name} → {predicted_class} ({confidence}%)")

    print("-" * 50)

print("\n✅ Testing completed")
