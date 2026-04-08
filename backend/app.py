from flask import Flask, request, jsonify
from flask_cors import CORS
from db_config import mysql

app = Flask(__name__)
CORS(app)

# ----------------------------
# MySQL Config
# ----------------------------
app.config['MYSQL_HOST'] = 'localhost'
app.config['MYSQL_USER'] = 'root'
app.config['MYSQL_PASSWORD'] = '@Abh616yuday'
app.config['MYSQL_DB'] = 'bloodbank'

mysql.init_app(app)

# ----------------------------
# Helper: Convert SQL rows → JSON
# ----------------------------
def fetch_all_as_dict(cursor):
    rows = cursor.fetchall()
    columns = [col[0] for col in cursor.description]
    return [dict(zip(columns, row)) for row in rows]


# ----------------------------
# 1. Add Donor
# ----------------------------
@app.route('/donors', methods=['POST'])
def add_donor():
    try:
        data = request.get_json()
        cur = mysql.connection.cursor()
        cur.execute("""
            INSERT INTO donors (name, age, blood_group, phone, location)
            VALUES (%s, %s, %s, %s, %s)
        """, (
            data['name'], data['age'], data['blood_group'],
            data['phone'], data['location']
        ))
        mysql.connection.commit()
        cur.close()
        return jsonify({"message": "Donor added"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 2. Get Donors
# ----------------------------
@app.route('/donors', methods=['GET'])
def get_donors():
    try:
        cur = mysql.connection.cursor()
        cur.execute("SELECT * FROM donors")
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 3. Add Inventory
# ----------------------------
@app.route('/inventory', methods=['POST'])
def add_inventory():
    try:
        data = request.get_json()
        cur = mysql.connection.cursor()
        cur.execute("""
            INSERT INTO blood_inventory (blood_group, units_available, expiry_date)
            VALUES (%s, %s, %s)
        """, (data['blood_group'], data['units'], data['expiry_date']))
        mysql.connection.commit()
        cur.close()
        return jsonify({"message": "Inventory added"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 4. Get Inventory
# ----------------------------
@app.route('/inventory', methods=['GET'])
def get_inventory():
    try:
        cur = mysql.connection.cursor()
        cur.execute("SELECT * FROM blood_inventory")
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 5. Create Request
# ----------------------------
@app.route('/requests', methods=['POST'])
def create_request():
    try:
        data = request.get_json()
        cur = mysql.connection.cursor()
        cur.execute("""
            INSERT INTO requests (recipient_id, blood_group, units_required)
            VALUES (%s, %s, %s)
        """, (data['recipient_id'], data['blood_group'], data['units']))
        mysql.connection.commit()
        cur.close()
        return jsonify({"message": "Request created"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 6. Approve Request
# ----------------------------
@app.route('/requests/<int:req_id>/approve', methods=['POST'])
def approve_request(req_id):
    try:
        cur = mysql.connection.cursor()
        cur.execute("CALL approve_request(%s)", (req_id,))
        mysql.connection.commit()
        cur.close()
        return jsonify({"message": "Request approved"})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 7. Compatible Donors
# ----------------------------
@app.route('/compatible-donors/<blood_group>', methods=['GET'])
def compatible_donors(blood_group):
    try:
        cur = mysql.connection.cursor()
        cur.execute("""
            SELECT d.*
            FROM donors d
            JOIN blood_compatibility bc ON d.blood_group = bc.donor_group
            WHERE bc.recipient_group = %s AND d.eligibility_status = TRUE
        """, (blood_group,))
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 8. Eligible Donors  (FIXED: now returns dicts)
# ----------------------------
@app.route('/donors/eligible', methods=['GET'])
def eligible_donors():
    try:
        cur = mysql.connection.cursor()
        cur.execute("SELECT * FROM donors WHERE eligibility_status=TRUE")
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 9. Pending Requests  (FIXED: now returns dicts)
# ----------------------------
@app.route('/requests/pending', methods=['GET'])
def pending_requests():
    try:
        cur = mysql.connection.cursor()
        cur.execute("SELECT * FROM requests WHERE status='PENDING'")
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 10. All Requests  (FIXED: now returns dicts)
# ----------------------------
@app.route('/requests', methods=['GET'])
def get_requests():
    try:
        cur = mysql.connection.cursor()
        cur.execute("SELECT * FROM requests")
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# 11. Inventory Summary  (FIXED: now returns dicts)
# ----------------------------
@app.route('/inventory/summary', methods=['GET'])
def inventory_summary():
    try:
        cur = mysql.connection.cursor()
        cur.execute("""
            SELECT blood_group, SUM(units_available) AS total_units
            FROM blood_inventory
            GROUP BY blood_group
        """)
        data = fetch_all_as_dict(cur)
        cur.close()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ----------------------------
# Run Server
# ----------------------------
if __name__ == '__main__':
    app.run(debug=True)
