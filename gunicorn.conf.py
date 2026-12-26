import os

bind = f"0.0.0.0:{os.environ.get('PORT', '7860')}"
workers = 1          # one copy of the models in memory (fits a 512 MB instance)
threads = 4
timeout = 120
accesslog = "-"
