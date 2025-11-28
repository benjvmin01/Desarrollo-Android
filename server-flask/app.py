import os
import base64
import uuid
from datetime import datetime
from flask import Flask, request, jsonify, send_from_directory
from flask_sqlalchemy import SQLAlchemy
from flask_cors import CORS

# ================= CONFIGURACIÓN BLINDADA =================
app = Flask(__name__)
CORS(app) # Permite conexiones desde Flutter

# 1. Configuración de Rutas Absolutas (Evita BD fantasma)
basedir = os.path.abspath(os.path.dirname(__file__))
db_path = os.path.join(basedir, 'denuncias.db')
UPLOAD_DIR = os.path.join(basedir, "uploads")

# 2. Configuración de Flask
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///' + db_path
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
os.makedirs(UPLOAD_DIR, exist_ok=True)

# 3. ¡CHIVATO! (Imprime dónde está la BD al iniciar)
print("="*50)
print(f"✅ BASE DE DATOS: {db_path}")
print(f"✅ CARPETA FOTOS: {UPLOAD_DIR}")
print("="*50)

db = SQLAlchemy(app)

# ================= MODELO DE BASE DE DATOS =================
class Denuncia(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    correo = db.Column(db.String(120), nullable=False)
    descripcion = db.Column(db.Text, nullable=False)
    latitud = db.Column(db.Float, nullable=True)
    longitud = db.Column(db.Float, nullable=True)
    image_filename = db.Column(db.String(255), nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow, nullable=False)

    def to_dict(self):
        # Genera la URL pública
        root = request.url_root.rstrip('/')
        return {
            "id": self.id,
            "correo": self.correo,
            "descripcion": self.descripcion,
            "ubicacion": {
                "lat": self.latitud,
                "lng": self.longitud
            },
            "image_url": f"{root}/uploads/{self.image_filename}",
            "fecha": self.created_at.strftime("%Y-%m-%d %H:%M")
        }

# Inicializar la BD al arrancar
with app.app_context():
    db.create_all()

# ================= RUTAS (ENDPOINTS) =================

# 1. LISTAR
@app.route("/api/denuncias", methods=["GET"])
def list_denuncias():
    try:
        items = Denuncia.query.order_by(Denuncia.id.desc()).all()
        return jsonify([i.to_dict() for i in items]), 200
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# 2. CREAR (Con validación DUOC)
@app.route("/api/denuncias", methods=["POST"])
def create_denuncia():
    data = request.get_json(silent=True) or {}
    
    correo = data.get("correo")
    descripcion = data.get("descripcion")
    img_b64 = data.get("foto") 
    ubicacion = data.get("ubicacion", {})

    # Validación 1: Campos obligatorios
    if not correo or not descripcion or not img_b64:
        return jsonify({"error": "Faltan datos obligatorios"}), 400

    # Validación 2: Correo Institucional (Backend)
    if not correo.lower().endswith("@duocuc.cl"):
        return jsonify({"Solo se permiten correos @duocuc.cl"}), 400

    # Procesar imagen
    try:
        if "," in img_b64:
            img_b64 = img_b64.split(",")[1]
        
        raw_image = base64.b64decode(img_b64, validate=True)
        filename = f"{uuid.uuid4().hex}.jpg"
        file_path = os.path.join(UPLOAD_DIR, filename)
        
        with open(file_path, "wb") as f:
            f.write(raw_image)
            
    except Exception as e:
        return jsonify({"error": f"Error imagen: {str(e)}"}), 400

    # Guardar en BD
    try:
        nueva = Denuncia(
            correo=correo,
            descripcion=descripcion,
            latitud=ubicacion.get("lat"),
            longitud=ubicacion.get("lng"),
            image_filename=filename
        )
        db.session.add(nueva)
        db.session.commit()
        return jsonify(nueva.to_dict()), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({"error": f"Error BD: {str(e)}"}), 500

# 3. DETALLE
@app.route("/api/denuncias/<int:id>", methods=["GET"])
def get_denuncia_detail(id):
    item = Denuncia.query.get(id)
    if not item:
        return jsonify({"error": "No encontrado"}), 404
    return jsonify(item.to_dict()), 200

# 4. ELIMINAR (Movido aquí para que funcione)
@app.route("/api/denuncias/<int:id>", methods=["DELETE"])
def delete_denuncia(id):
    try:
        denuncia = Denuncia.query.get(id)
        if not denuncia:
            return jsonify({"error": "No encontrado"}), 404

        # Intentar borrar foto (sin romper todo si falla)
        try:
            if denuncia.image_filename:
                path = os.path.join(UPLOAD_DIR, denuncia.image_filename)
                if os.path.exists(path):
                    os.remove(path)
        except Exception as e:
            print(f"Advertencia: No se pudo borrar imagen física: {e}")

        db.session.delete(denuncia)
        db.session.commit()
        
        return jsonify({"message": "Eliminado"}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({"error": str(e)}), 500

# 5. SERVIR IMÁGENES
@app.route('/uploads/<filename>')
def serve_image(filename):
    return send_from_directory(UPLOAD_DIR, filename)

# ================= EJECUCIÓN =================
if __name__ == "__main__":
    # Esto debe ir AL FINAL de todo
    app.run(host="0.0.0.0", port=5000, debug=True)