from flask import Flask

app = Flask(__name__)


@app.route("/")
def hello():
    return """
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <title>Nilfgaard Cloud</title>
        <style>
            body {
                background: #101010;
                color: #d4af37;
                font-family: monospace;
                text-align: center;
                padding-top: 70px;
            }
            pre {
                font-size: 20px;
                line-height: 1.2;
            }
            p {
                color: #999;
            }
        </style>
    </head>
    <body>
        <h1>Hi, I'm Emhyr (Andrey Gorbunov)!</h1>
        <h2>It's my project.</h2>

        <pre>
                   |
            \\      |      /
             \\     |     /
        --    \\    |    /    --
          \\    .-------.    /
           \\  /#########\\  /
        -----|###########|-----
           /  \\#########/  \\
          /    '-------'    \\
        --    /    |    \\    --
             /     |     \\
            /      |      \\
                   |
        </pre>

        <p>Infrastructure as Code | ITMO University</p>
    </body>
    </html>
    """


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)