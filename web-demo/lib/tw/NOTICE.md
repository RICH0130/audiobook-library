# 第三方元件

- `voice-xinran.onnx`、`voice-male.onnx`：PrimeTTS v2 與 v2.1，作者 Luigi，Apache-2.0（見 PrimeTTS-LICENSE.txt）。
  來源 https://huggingface.co/Luigi/PrimeTTS ，版本 b5caa8c9331d66256ade4da281b3a350f8242432。
  已修改：權重改以 16 位元儲存，載入時還原為 32 位元，以縮小下載量。聲音為 AI 合成。
- `front.js`：依 PrimeTTS 的 frontend_bopomofo.py 格式改寫成 JavaScript，並加上台灣讀音表。
- `ort*`：ONNX Runtime Web 1.31.1，Microsoft，MIT。
- `pinyin-pro.js`：pinyin-pro 3.29.5，MIT。
- `opencc-t2cn.js`：opencc-js 1.4.2，MIT；字典來自 OpenCC，Apache-2.0。
- `cmu.json`：CMU Pronouncing Dictionary（cmu-pronouncing-dictionary 3.0.0，ISC）。
