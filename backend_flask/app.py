# app.py
import os
import base64
import uuid
from datetime import datetime, timedelta
from flask import Flask, request, jsonify, send_from_directory
from flask_sqlalchemy import SQLAlchemy
from flask_cors import CORS
from werkzeug.security import generate_password_hash, check_password_hash
from dotenv import load_dotenv

# JWT
from flask_jwt_extended import (
    JWTManager, create_access_token, jwt_required,
    get_jwt_identity
)

# ---------------- load env ----------------
load_dotenv()  # carga .env si está presente

SECRET_KEY = os.environ.get("SECRET_KEY")
JWT_SECRET_KEY = os.environ.get("JWT_SECRET_KEY")
# opcional: cambiar expiración vía ENV
JWT_EXPIRES_MIN = int(os.environ.get("JWT_EXPIRES_MIN", "60"))

if not SECRET_KEY or not JWT_SECRET_KEY:
    raise RuntimeError("Debes configurar SECRET_KEY y JWT_SECRET_KEY en las variables de entorno (.env).")

# ================= CONFIGURACIÓN BLINDADA =================
app = Flask(__name__)
CORS(app)  # Permite conexiones desde Flutter

# Flask config
basedir = os.path.abspath(os.path.dirname(__file__))
db_path = os.path.join(basedir, 'denuncias.db')
UPLOAD_DIR = os.path.join(basedir, "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)

app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///' + db_path
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
app.config['SECRET_KEY'] = SECRET_KEY
app.config['JWT_SECRET_KEY'] = JWT_SECRET_KEY
app.config['JWT_ACCESS_TOKEN_EXPIRES'] = timedelta(minutes=JWT_EXPIRES_MIN)

# Chivato
print("="*50)
print(f"✅ BASE DE DATOS: {db_path}")
print(f"✅ CARPETA FOTOS: {UPLOAD_DIR}")
print("="*50)

db = SQLAlchemy(app)
jwt = JWTManager(app)

# ================= MODELOS =================
class User(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(120), nullable=True)
    email = db.Column(db.String(120), unique=True, nullable=False)
    password_hash = db.Column(db.String(255), nullable=False)

    def check_password(self, raw):
        return check_password_hash(self.password_hash, raw)

class Denuncia(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    correo = db.Column(db.String(120), nullable=False)
    descripcion = db.Column(db.Text, nullable=False)
    latitud = db.Column(db.Float, nullable=True)
    longitud = db.Column(db.Float, nullable=True)
    image_filename = db.Column(db.String(255), nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow, nullable=False)

    def to_dict(self):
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

# Inicializar la BD y seed usuario demo si no existe
with app.app_context():
    db.create_all()
    demo_email = "alumno@duocuc.cl"
    demo = User.query.filter_by(email=demo_email).first()
    if not demo:
        demo = User(
            name="Alumno Demo",
            email=demo_email,
            password_hash=generate_password_hash("password123")
        )
        db.session.add(demo)
        db.session.commit()
        print(f"✅ Usuario demo creado: {demo_email} / password: password123")

# ================= RUTAS =================

# ---------- AUTH: login ----------
@app.route("/api/login", methods=["POST"])
def login():
    data = request.get_json() or {}
    email = (data.get("email") or "").strip().lower()
    password = data.get("password") or ""

    if not email or not password:
        # 422: formato/valores inválidos
        return jsonify({"msg": "Email y password son requeridos"}), 422

    user = User.query.filter_by(email=email).first()
    if not user or not user.check_password(password):
        return jsonify({"msg": "Credenciales inválidas"}), 401

    additional_claims = {"name": user.name}
    access_token = create_access_token(identity=user.email, additional_claims=additional_claims)
    return jsonify(access_token=access_token), 200

# ---------- LISTAR (público) ----------
@app.route("/api/denuncias", methods=["GET"])
def list_denuncias():
    try:
        items = Denuncia.query.order_by(Denuncia.id.desc()).all()
        return jsonify([i.to_dict() for i in items]), 200
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ---------- CREAR (PROTEGIDO) ----------
@app.route("/api/denuncias", methods=["POST"])
@jwt_required()
def create_denuncia():
    data = request.get_json(silent=True) or {}

    correo = data.get("correo")
    descripcion = data.get("descripcion")
    img_b64 = data.get("foto")  # se espera base64 en JSON
    ubicacion = data.get("ubicacion", {})

    # Validaciones
    if not correo or not descripcion or not img_b64:
        return jsonify({"error": "Faltan datos obligatorios"}), 422

    if not correo.lower().endswith("@duocuc.cl"):
        return jsonify({"error": "Solo se permiten correos @duocuc.cl"}), 422

    # Procesar imagen (base64)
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

# ---------- DETALLE (público) ----------
@app.route("/api/denuncias/<int:id>", methods=["GET"])
def get_denuncia_detail(id):
    item = Denuncia.query.get(id)
    if not item:
        return jsonify({"error": "No encontrado"}), 404
    return jsonify(item.to_dict()), 200

# ---------- ELIMINAR (PROTEGIDO) ----------
@app.route("/api/denuncias/<int:id>", methods=["DELETE"])
@jwt_required()
def delete_denuncia(id):
    try:
        denuncia = Denuncia.query.get(id)
        if not denuncia:
            return jsonify({"error": "No encontrado"}), 404

        # borrar foto en filesystem (si existe)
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

# ---------- SERVIR IMÁGENES ----------
@app.route('/uploads/<filename>')
def serve_image(filename):
    return send_from_directory(UPLOAD_DIR, filename)

# =================== JWT error handlers ===================
@jwt.unauthorized_loader
def missing_token_callback(reason):
    return jsonify({"msg": "Token faltante: " + str(reason)}), 401

@jwt.invalid_token_loader
def invalid_token_callback(reason):
    return jsonify({"msg": "Token inválido: " + str(reason)}), 401

@jwt.expired_token_loader
def expired_token_callback(jwt_header, jwt_payload):
    return jsonify({"msg": "Token expirado"}), 401

# ------------------ Run ------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
