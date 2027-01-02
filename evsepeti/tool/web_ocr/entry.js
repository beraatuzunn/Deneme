// flutter_paddle_ocr_v5'in web tarafı `window.PaddleOCR` bekler.
import { PaddleOCR } from '@paddleocr/paddleocr-js';

// package.json'daki onnxruntime-web sürümüyle aynı olmalı.
const wasmPaths = 'https://cdn.jsdelivr.net/npm/onnxruntime-web@1.24.3/dist/';

// Tek dosyalık pakette wasm yolu kendiliğinden bulunamaz, worker da açılamaz.
const create = (options = {}) =>
  PaddleOCR.create({
    ...options,
    worker: false,
    ortOptions: { wasmPaths, ...options.ortOptions },
  });

// Eklentinin `PaddleOCR.create` ya da `PaddleOCR.PaddleOCR.create` çağırması
// fark etmesin diye iki ad da verilir.
window.PaddleOCR = { create, PaddleOCR: { create } };
