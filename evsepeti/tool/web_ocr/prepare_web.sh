#!/usr/bin/env bash
# web/paddleocr_bundle.js dosyasını üretir (Node 18+ gerekir).
set -e
cd "$(dirname "$0")"
npm ci
npm run build
