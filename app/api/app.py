from flask import Flask, jsonify, request
from flask_cors import CORS
import psycopg2
import os

app = Flask(__name__)
CORS(app)

def get_db_connection():
    conn = psycopg2.connect(
        host=os.environ.get('DB_HOST', 'notes-db'),
        database=os.environ.get('DB_NAME', 'notes'),
        user=os.environ.get('DB_USER', 'postgres'),
        password=os.environ.get('DB_PASSWORD', 'password')
    )
    return conn

@app.route('/notes', methods=['GET'])
def get_notes():
    try:
        conn = get_db_connection()
        cur = conn.cursor()
        cur.execute('CREATE TABLE IF NOT EXISTS notes (id SERIAL PRIMARY KEY, content TEXT);')
        conn.commit()
        cur.execute('SELECT content FROM notes;')
        notes = cur.fetchall()
        cur.close()
        conn.close()
        return jsonify([note[0] for note in notes])
    except Exception as e:
        return str(e), 500

@app.route('/add', methods=['POST'])
def add_note():
    content = request.json['content']
    conn = get_db_connection()
    cur = conn.cursor()
    cur.execute('INSERT INTO notes (content) VALUES (%s)', (content,))
    conn.commit()
    cur.close()
    conn.close()
    return jsonify({"status": "success"}), 201

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)