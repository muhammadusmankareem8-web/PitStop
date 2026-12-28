(() => {
  'use strict';
  async function preview(file) {
    if (!file || !file.size) return 'error:Empty file. Select a photo.';
    if (file.size > 5 * 1024 * 1024) return 'error:Choose a photo up to 5 MB.';
    const header = new Uint8Array(await file.slice(0, 8).arrayBuffer());
    const png = [137,80,78,71,13,10,26,10].every((v,i) => header[i] === v);
    const jpg = header[0] === 255 && header[1] === 216 && header[2] === 255;
    if (!png && !jpg) return 'error:Only JPG and PNG files are supported.';
    const url = URL.createObjectURL(file);
    try {
      const image = new Image();
      image.src = url;
      try { await image.decode(); }
      catch { return 'error:Browser could not decode the image. Try a different file.'; }
      const w = image.naturalWidth, h = image.naturalHeight;
      if (w * h > 40000000) return 'error:Choose a photo below 40 megapixels.';
      const canvas = document.createElement('canvas');
      const ctx = canvas.getContext('2d');
      if (!ctx) return 'error:Browser canvas unavailable. Reload Chrome.';
      for (const edge of [800,640,512,384,256]) {
        const ratio = Math.min(1, edge / Math.max(w,h));
        canvas.width = Math.max(1,Math.round(w*ratio));
        canvas.height = Math.max(1,Math.round(h*ratio));
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(0,0,canvas.width,canvas.height);
        ctx.drawImage(image,0,0,canvas.width,canvas.height);
        const data = canvas.toDataURL('image/jpeg',0.84).split(',')[1];
        if (data && data.length * 0.75 <= 160 * 1024) return data;
      }
      return 'error:Preview too large. Try a smaller photo.';
    } finally { URL.revokeObjectURL(url); }
  }

  window.pitStopPickPhoto = () => new Promise(resolve => {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = 'image/jpeg,image/png,.jpg,.jpeg,.png';
    input.hidden = true;
    document.body.appendChild(input);
    function finish(value) {
      input.remove();
      resolve(value);
    }
    input.oncancel = () => finish('');
    input.onchange = async () => {
      const file = input.files[0];
      if (!file) return finish('');
      try { finish(await preview(file)); }
      catch (error) {
        console.error('Vehicle preview failed', error);
        finish('error:Could not read the selected file. Try a local copy.');
      }
    };
    try { input.click(); }
    catch { finish('error:Browser blocked file selection. Retry in Chrome.'); }
  });
})();
