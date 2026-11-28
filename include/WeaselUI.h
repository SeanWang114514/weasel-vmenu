#pragma once

#include <WeaselIPCData.h>
#include <vector>
#include <regex>
#include <iterator>
#include <d2d1.h>
#include <dwrite_2.h>
#include <memory>
#include <functional>
#include <WeaselUtility.h>

namespace weasel {

enum ClientCapabilities {
  INLINE_PREEDIT_CAPABLE = 1,
};

class UIImpl;
class DirectWriteResources;
template <class T>
using an = std::shared_ptr<T>;

using PDWR = an<DirectWriteResources>;
//
// 输入法界面接口类
//
class UI {
 public:
  UI() : pimpl_(0) {}

  virtual ~UI() {
    if (pimpl_)
      Destroy(true);
    if (pDWR) {
      pDWR.reset();
    }
  }

  // 创建输入法界面
  bool Create(HWND parent);

  // 销毁界面
  void Destroy(bool full = false);

  // 界面显隐
  void Show();
  void Hide();
  void ShowWithTimeout(size_t millisec);
  bool IsCountingDown() const;
  bool IsShown() const;

  // 重绘界面
  void Refresh();

  // 置输入焦点位置（光标跟随时移动候选窗）但不重绘
  void UpdateInputPosition(RECT const& rc);

  // 更新界面显示内容
  void Update(Context const& ctx, Status const& status);

  Context& ctx() { return ctx_; }
  Context& octx() { return octx_; }
  Status& status() { return status_; }
  UIStyle& style() { return style_; }
  UIStyle& ostyle() { return ostyle_; }
  PDWR pdwr() { return pDWR; }
  bool GetIsReposition();

  std::function<void(size_t* const, size_t* const, bool* const, bool* const)>&
  uiCallback() {
    return _UICallback;
  }
  void SetUICallBack(
      std::function<
          void(size_t* const, size_t* const, bool* const, bool* const)> const&
          func) {
    _UICallback = func;
  }

 private:
  UIImpl* pimpl_;
  PDWR pDWR;

  Context ctx_;
  Context octx_;
  Status status_;
  UIStyle style_;
  UIStyle ostyle_;
  std::function<void(size_t* const, size_t* const, bool* const, bool* const)>
      _UICallback;
};

class DirectWriteResources {
 public:
  DirectWriteResources(weasel::UIStyle& style, UINT dpi);
  ~DirectWriteResources();

  HRESULT InitResources(const std::wstring& label_font_face,
                        const int& label_font_point,
                        const std::wstring& font_face,
                        const int& font_point,
                        const std::wstring& comment_font_face,
                        const int& comment_font_point,
                        const bool& vertical_text = false);
  HRESULT InitResources(const UIStyle& style, const UINT& dpi);

  HRESULT CreateTextLayout(const std::wstring& text,
                           const int& nCount,
                           IDWriteTextFormat1* const txtFormat,
                           const float& width,
                           const float& height) {
    return pDWFactory->CreateTextLayout(
        text.c_str(), nCount, txtFormat, width, height,
        reinterpret_cast<IDWriteTextLayout**>(
            pTextLayout.ReleaseAndGetAddressOf()));
  }
  void DrawRect(D2D1_RECT_F* const rect,
                const float& strokeWidth = 1.0f,
                ID2D1StrokeStyle* const sstyle = (ID2D1StrokeStyle*)0) {
    pRenderTarget->DrawRectangle(rect, pBrush.Get(), strokeWidth, sstyle);
  }
  HRESULT GetLayoutOverhangMetrics(DWRITE_OVERHANG_METRICS* overhangMetrics) {
    return pTextLayout->GetOverhangMetrics(overhangMetrics);
  }
  HRESULT GetLayoutMetrics(DWRITE_TEXT_METRICS* metrics) {
    return pTextLayout->GetMetrics(metrics);
  }
  HRESULT SetLayoutReadingDirection(const DWRITE_READING_DIRECTION& direct) {
    return pTextLayout->SetReadingDirection(direct);
  }
  HRESULT SetLayoutFlowDirection(const DWRITE_FLOW_DIRECTION& direct) {
    return pTextLayout->SetFlowDirection(direct);
  }
  // [vmenu-fixed] 固定格宽：候选词装不下时按**字符**裁掉，并以「…」收尾。
  //   只在「文本比 rect 宽」时生效 —— 装得下的文本渲染结果与原来完全一致，
  //   所以普通打字的候选词、以及各处按自己真实宽度给出的 rect 都不受影响。
  HRESULT SetLayoutWordWrapping(const DWRITE_WORD_WRAPPING& wrapping) {
    return pTextLayout->SetWordWrapping(wrapping);
  }
  HRESULT SetLayoutEllipsisTrimming(IDWriteTextFormat* const pFormat) {
    ComPtr<IDWriteInlineObject> sign;
    HRESULT hr = pDWFactory->CreateEllipsisTrimmingSign(
        pFormat, sign.ReleaseAndGetAddressOf());
    if (FAILED(hr))
      return hr;
    DWRITE_TRIMMING trimming = {DWRITE_TRIMMING_GRANULARITY_CHARACTER, 0, 0};
    return pTextLayout->SetTrimming(&trimming, sign.Get());
  }
  void DrawTextLayoutAt(const D2D1_POINT_2F& point) {
    pRenderTarget->DrawTextLayout(point, pTextLayout.Get(), pBrush.Get(),
                                  D2D1_DRAW_TEXT_OPTIONS_ENABLE_COLOR_FONT);
  }
  // [vmenu-clip] Hard-clip drawing to the given rect (DIP coordinates of the
  // DC render target). Glyph overhang / antialiasing / font fallback can make
  // DirectWrite ink spill past the layout width, bleeding into the neighbouring
  // grid cell; a push/pop axis-aligned clip guarantees the cell boundary.
  // Scoped via RAII so the clip is popped even if drawing throws.
  class ScopedClip {
   public:
    ScopedClip(const ComPtr<ID2D1DCRenderTarget>& rt,
               const D2D1_RECT_F& rect)
        : rt_(rt.Get()), ok_(false) {
      if (rt_) {
        rt_->PushAxisAlignedClip(rect, D2D1_ANTIALIAS_MODE_PER_PRIMITIVE);
        ok_ = true;
      }
    }
    ~ScopedClip() {
      if (ok_ && rt_)
        rt_->PopAxisAlignedClip();
    }
    ScopedClip(const ScopedClip&) = delete;
    ScopedClip& operator=(const ScopedClip&) = delete;

   private:
    ID2D1DCRenderTarget* rt_;
    bool ok_;
  };
  HRESULT CreateBrush(const D2D1_COLOR_F& color) {
    return pRenderTarget->CreateSolidColorBrush(
        color, pBrush.ReleaseAndGetAddressOf());
  }
  void ResetLayout() { pTextLayout.Reset(); }
  void SetBrushColor(const D2D1_COLOR_F& color) { pBrush->SetColor(color); }
  void SetDpi(const UINT& dpi);

  float dpiScaleFontPoint, dpiScaleLayout;
  ComPtr<ID2D1Factory> pD2d1Factory;
  ComPtr<IDWriteFactory2> pDWFactory;
  ComPtr<ID2D1DCRenderTarget> pRenderTarget;
  ComPtr<IDWriteTextFormat1> pPreeditTextFormat;
  ComPtr<IDWriteTextFormat1> pTextFormat;
  ComPtr<IDWriteTextFormat1> pLabelTextFormat;
  ComPtr<IDWriteTextFormat1> pCommentTextFormat;
  ComPtr<IDWriteTextLayout2> pTextLayout;
  ComPtr<ID2D1SolidColorBrush> pBrush;

 private:
  UIStyle& _style;
  void _ParseFontFace(const std::wstring& fontFaceStr,
                      DWRITE_FONT_WEIGHT& fontWeight,
                      DWRITE_FONT_STYLE& fontStyle);
  void _SetFontFallback(ComPtr<IDWriteTextFormat1>& pTextFormat,
                        const std::vector<std::wstring>& fontVector);
};
}  // namespace weasel
