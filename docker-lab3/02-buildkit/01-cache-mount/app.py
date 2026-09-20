from flask import Flask

app = Flask(__name__)


@app.get("/")
def index():
    return "lab3 cache-mount demo\n"


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
