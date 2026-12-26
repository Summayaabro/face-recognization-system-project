# Face Recognition System

A web application that registers people (with their consent) and recognizes them in uploaded photos or through the browser's webcam. Built with Python, Flask, OpenCV and SQLite.

| | |
|---|---|
| **Project name** | Face Recognition System |
| **Live URL** | _Not deployed yet. Add it after following [Deployment](#deployment)._ |
| **GitHub repository** | _Not pushed yet. Add the link here._ |

![Dashboard](docs/dashboard.png)

## Features

- **Dashboard:** registered people, face samples, recognition events, known and unknown counts, 7-day activity.
- **Registration:** name, unique ID, consent checkbox, 1-5 photos from webcam or upload. Rejects photos with no face or several faces, tiny, dark or blurry faces, mixed identities, duplicate IDs and already registered faces.
- **Image recognition:** multiple faces, bounding boxes, similarity scores, "Unknown Person", annotated image download.
- **Live recognition:** webcam frames analyzed about once a second, front/back camera switch, clear permission errors.
- **People:** search and delete. Deletion removes face data and the name from past history.
- **History:** timestamps, filters, delete one or all, CSV export.
- **Privacy:** a private workspace per browser, encrypted face data, automatic expiry, "erase all my data".

## How recognition works

1. **Detection** (where is a face?): the YuNet neural network returns a box and five landmarks for each face.
2. **Alignment:** each face is rotated and cropped to 112 x 112 using the landmarks.
3. **Embedding** (whose face?): the SFace neural network turns the crop into 128 numbers that describe identity.
4. **Matching:** cosine similarity against every registered sample. The best match is accepted only if it reaches the threshold (default 0.40); otherwise the face is "Unknown Person".

The percentage shown is cosine similarity. It is **not** the probability that the match is correct. No model is trained on your data: registering just stores embeddings.

### Accuracy check

Measured on the AT&T (ORL) research face set: 40 people, 3 photos enrolled for each of 30 people, the other 10 people used as strangers. Images are upscaled and padded before analysis. The images are not part of this repository.

| Threshold | Correct names (210 photos) | Wrong names | Strangers accepted (70 photos) |
|---|---|---|---|
| 0.363 | 210 | 0 | 2 |
| **0.40** | **210** | **0** | **1** |
| 0.45 | 210 | 0 | 0 |

These photos are frontal and taken in controlled conditions. Expect worse results with poor light, side views, masks, glasses changes or large age gaps. The threshold was chosen using this same set, so treat the figures as indicative.

## Technology

Python 3.13, Flask, OpenCV (YuNet + SFace), NumPy, Pillow, SQLite, cryptography (Fernet), Gunicorn, plain HTML/CSS/JavaScript. No external CDN.

## Project structure

```
app.py                 entry point
face_app/
  config.py            settings from environment variables
  engine.py            image validation, detection, embedding, matching
  database.py          SQLite storage with encryption
  routes.py            pages and JSON API
  security.py          workspaces, CSRF, rate limit, security headers
templates/  static/    user interface
models/                ONNX models
scripts/               model download and checksum
tests/                 automated tests
Dockerfile  render.yaml  gunicorn.conf.py   deployment
```

## Run locally

Requires Python 3.11 or newer (tested on 3.13).

```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python scripts/download_models.py   # fetches the 37 MB model if missing, verifies both
python app.py
```

Open http://localhost:5000. Browsers allow the webcam on `localhost` or HTTPS only, so opening the app by a LAN IP address over HTTP will not give camera access.

## Tests

```bash
pip install -r requirements-dev.txt
pytest
```

## Configuration

All settings are optional environment variables; see [.env.example](.env.example). The app does not load `.env` files itself.

| Variable | Default | Meaning |
|---|---|---|
| `SECRET_KEY` | generated | signs session cookies |
| `FACE_DATA_KEY` | generated | encrypts face data; changing it makes old records unreadable |
| `DATA_DIR` | `instance` | database and generated keys |
| `MATCH_THRESHOLD` | `0.40` | higher is stricter |
| `RETENTION_HOURS` | `24` | erase inactive visitors' data (`0` disables) |
| `MAX_PEOPLE` | `50` | per browser |

## Deployment

The app is one Docker container that needs about 350-450 MB of RAM and HTTPS for the webcam. `render.yaml` targets **Render's free web service**.

1. Create an empty repository on GitHub.
2. From the project folder:
   ```bash
   git init
   git add .
   git commit -m "Face Recognition System"
   git branch -M main
   git remote add origin https://github.com/YOUR-USERNAME/face-recognition-system.git
   git push -u origin main
   ```
   Use `git` or GitHub Desktop. GitHub's web uploader rejects files over 25 MB, and the recognition model is 37 MB.
3. Sign in at https://render.com, choose **New > Blueprint**, connect the repository and apply. Render reads `render.yaml`, builds the Dockerfile and generates both secret keys.
4. Open the `https://....onrender.com` address it shows. Test registration, image recognition and the live camera on a second device, then add both links at the top of this file.

Things to know about the free plan:

- The service sleeps after 15 minutes without visitors; the next visit takes about a minute. Open it shortly before a demonstration.
- Its disk is temporary: registrations disappear on sleep, restart or redeploy. Permanent storage needs a paid disk mounted at `DATA_DIR`.
- It has a small CPU share, so live recognition will be slower than on a laptop.
- Terms change; check Render's current limits.

The same Dockerfile listens on port 7860, so it also works as a Hugging Face Docker Space (which currently requires a paid plan to create) by adding `sdk: docker` and `app_port: 7860` front matter to this README.

## Privacy and limitations

- Register people only with their consent. Face data is biometric data and may be regulated where you live.
- Uploaded images and video frames are not saved. Embeddings and thumbnails are encrypted; names, IDs and history are not.
- Encryption protects a leaked database file, not a compromised server. Locally, the generated key sits next to the database.
- "Private workspace" means a cookie in one browser. Another device or a cleared cookie starts empty. There are no user accounts.
- There is **no liveness detection**: a printed photo can be recognized. Do not use this for access control, exams, attendance penalties or other consequential decisions.

## API

State-changing requests need the `X-CSRF-Token` header and the session cookie.

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/stats` | dashboard figures |
| GET / POST | `/api/people` | list / register |
| DELETE | `/api/people/<id>` | delete a person |
| POST | `/api/recognize` | analyze an image (`image`, `source`) |
| GET / DELETE | `/api/history` | list / clear |
| DELETE | `/api/history/<id>` | delete one entry |
| GET | `/api/history.csv` | export |
| DELETE | `/api/workspace` | erase everything |

## Troubleshooting

| Problem | Fix |
|---|---|
| Camera blocked | Allow the camera in the browser's site settings and reload. |
| No face detected | Face the camera, improve lighting, move closer. |
| Known person shown as unknown | Delete and register again with 3-5 varied photos. |
| "Model file missing" | `python scripts/download_models.py` |

## Credits

YuNet (MIT) and SFace (Apache 2.0) from the [OpenCV Zoo](https://github.com/opencv/opencv_zoo). Inter and Space Grotesk fonts (SIL OFL).
