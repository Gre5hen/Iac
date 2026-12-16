from flask import Flask

app = Flask(__name__)


@app.route("/")
def hello():
    rays = "".join(
        f'<path d="M120 8 L131 51 L120 45 L109 51 Z" '
        f'transform="rotate({angle} 120 120)" />'
        for angle in range(0, 360, 30)
    )

    return f"""
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport"
              content="width=device-width, initial-scale=1.0">
        <title>Nilfgaard Cloud</title>

        <style>
            body {{
                background: #101010;
                color: #d4af37;
                font-family: monospace;
                text-align: center;
                padding: 50px 20px;
                margin: 0;
            }}

            .sun {{
                display: block;
                width: 240px;
                max-width: 100%;
                height: auto;
                margin: 30px auto;
            }}

            p {{
                color: #999;
            }}

            .version {{
                display: inline-block;
                margin-top: 15px;
                padding: 8px 16px;
                border: 1px solid #d4af37;
                border-radius: 5px;
                color: #d4af37;
            }}
        </style>
    </head>

    <body>
        <h1>Hi, I'm Emhyr (Andrey Gorbunov)!</h1>
        <h2>It's my project.</h2>

        <svg class="sun"
             xmlns="http://www.w3.org/2000/svg"
             viewBox="0 0 240 240"
             fill="#d4af37">

            {rays}

            <circle cx="120" cy="120" r="62"/>
        </svg>


        <p>Infrastructure as Code | ITMO University</p>

        <div class="version">Version 2.0</div>
    </body>
    </html>
    """


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)