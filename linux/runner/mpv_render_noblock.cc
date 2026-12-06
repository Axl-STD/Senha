// Envoltorio de mpv_render_context_render para media_kit_video (Linux).
//
// El plugin llama a mpv_render_context_render desde el hilo de raster de
// Flutter sin MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME, y libmpv por defecto
// bloquea hasta la hora del fotograma: ~33 ms por llamada a 30 fps, o sea el
// hilo de raster ocupado casi todo el tiempo (video a tirones, UI lenta).
// Este símbolo, exportado por el ejecutable, gana la resolución dinámica al de
// libmpv; añade BLOCK_FOR_TARGET_TIME=0 y delega en el real (~3 ms).
// shortcut: parche por interposición, quitar cuando media_kit_video pase
// MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME=0 en texture_gl.cc.
#include <dlfcn.h>

namespace {
struct RenderParam {  // == mpv_render_param (mpv/render.h)
  int type;
  void* data;
};
constexpr int kParamInvalid = 0;              // MPV_RENDER_PARAM_INVALID
constexpr int kParamBlockForTargetTime = 12;  // MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME
constexpr int kMaxParams = 32;
using RenderFn = int (*)(void*, RenderParam*);
}  // namespace

extern "C" __attribute__((visibility("default"))) int mpv_render_context_render(
    void* ctx, RenderParam* params) {
  static RenderFn real = reinterpret_cast<RenderFn>(
      dlsym(RTLD_NEXT, "mpv_render_context_render"));
  if (real == nullptr) return -1;  // MPV_ERROR_GENERIC: libmpv no cargada

  static int no_block = 0;
  RenderParam patched[kMaxParams + 2];
  int n = 0;
  for (; params != nullptr && params[n].type != kParamInvalid; n++) {
    if (params[n].type == kParamBlockForTargetTime || n == kMaxParams) {
      return real(ctx, params);  // ya lo fija el llamador (o lista rara): no tocar
    }
    patched[n] = params[n];
  }
  patched[n] = {kParamBlockForTargetTime, &no_block};
  patched[n + 1] = {kParamInvalid, nullptr};
  return real(ctx, patched);
}
