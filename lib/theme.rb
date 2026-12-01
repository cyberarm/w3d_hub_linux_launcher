module W3DHubLauncher
  LARGE_PADDING = 40
  PADDING = 20
  HALF_PADDING = 10
  QUARTER_PADDING = 5

  ALPHA_BLACK = 0x88_000000
  ALPHA_GRAY = 0x88_5e5c64
  TRANSLUCENT_GRAY = 0xaa_3d3846

  FONT_LIGHT = "#{ROOT_PATH}/media/fonts/NotoSans-Light.ttf"
  FONT_REGULAR = "#{ROOT_PATH}/media/fonts/NotoSans-Regular.ttf"
  FONT_BOLD = "#{ROOT_PATH}/media/fonts/NotoSans-Bold.ttf"
  FONT_BLACK = "#{ROOT_PATH}/media/fonts/NotoSans-Black.ttf"

  FONT_MONO = "#{ROOT_PATH}/media/fonts/NotoSansMono-Regular.ttf"

  NINE_SLICE_EDGE = 8
  NINE_SLICE_EDGE_SMALL = 4
  NINE_SLICE_EDGE_TINY = 2
  NINE_SLICE_ROUNDED = "#{ROOT_PATH}/media/ui/rounded.png"
  NINE_SLICE_ROUNDED_SMALL = "#{ROOT_PATH}/media/ui/rounded_small.png"
  NINE_SLICE_ROUNDED_TINY = "#{ROOT_PATH}/media/ui/rounded_small.png"
  NINE_SLICE_ROUNDED_LEFT = "#{ROOT_PATH}/media/ui/rounded_left.png"
  NINE_SLICE_ROUNDED_RIGHT = "#{ROOT_PATH}/media/ui/rounded_right.png"
  NINE_SLICE_ROUNDED_TOP = "#{ROOT_PATH}/media/ui/rounded_top.png"
  NINE_SLICE_ROUNDED_BOTTOM = "#{ROOT_PATH}/media/ui/rounded_bottom.png"
  NINE_SLICE_SQUARE = "#{ROOT_PATH}/media/ui/square.png"

  CTA_BUTTON_THEME = {
    color: 0xff_ffffff,
    background_nine_slice_color: 0xff_1c71d8,
    hover: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_3584e4
    },
    active: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_1a5fb4
    }
  }

  RED_BUTTON_THEME = {
    color: 0xff_ffffff,
    background_nine_slice_color: 0xff_a51d2d,
    hover: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_e01b24
    },
    active: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_c01c28
    }
  }

  UPDATE_BUTTON_THEME = {
    color: 0xff_ffffff,
    background_nine_slice_color: 0xff_e66100,
    hover: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_ff7800
    },
    active: {
      color: 0xff_ffffff,
      background_nine_slice_color: 0xff_c64600
    }
  }

  THEME = {
    TextBlock: {
      text_static: true,
      font: FONT_REGULAR,
      text_shadow: true,
      text_shadow_color: 0x44_000000
    },
    Link: {
      font: FONT_REGULAR,
      color: 0xff_bbbbbb,
      hover: {
        color: 0xff_ffffff
      },
      active: {
        color: 0xff_888888
      }
    },
    Inscription: {
      text_size: 18
    },
    Para: {
      text_size: 20
    },
    Caption: {
      font: FONT_BOLD
    },
    Tagline: {
      font: FONT_BOLD
    },
    Subtitle: {
      font: FONT_BOLD
    },
    Title: {
      font: FONT_BOLD
    },
    Banner: {
      font: FONT_BLACK
    },
    Button: {
      font: FONT_BOLD,
      text_shadow: false,
      color: 0xff_ffffff,
      background: 0,#x88_5e5c64,
      padding_left: HALF_PADDING,
      padding_right: HALF_PADDING,
      border_color: 0,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: 0x88_5e5c64,
      border_thickness: 0,
      hover: {
        color: 0xcc_ffffff,
        background: 0,
        background_nine_slice_color: 0xff_5e5c64
      },
      active: {
        color: 0x88_ffffff,
        background: 0,
        background_nine_slice_color: 0xaa_5e5c64
      },
      disabled: {
        color: 0x88_c0bfbc,
        background: 0,
        background_nine_slice_color: 0xaa_77767b
      }
    },
    ToggleButton: {
      image_height: PADDING + HALF_PADDING,
      checkmark_image: "#{ROOT_PATH}/media/icons/checkmark.png"
    },
    EditLine: {
      font: FONT_REGULAR
    },
    ListBox: {
      text_align: :left,
      text_size: 24,
      font: FONT_REGULAR,
      padding_left: HALF_PADDING
      # background: 0xaa_000000,
      # border_color: 0xff_000000,
      # hover: {
      #   background: 0xaa_222222
      # },
      # active: {
      #   background: 0xaa_444444
      # }
    },
    Menu: {
      border_thickness: 1,
      border_color: 0xff_000000
    },
    MenuItem: {
      text_size: 24,
      text_align: :left,
      font: FONT_REGULAR,
      background_nine_slice: NINE_SLICE_SQUARE,
      background: 0xee_000000,
      border_color: 0xaa_000000,
      hover: {
        background: 0xee_222222
      },
      active: {
        background: 0xee_444444
      }
    },
    Progress: {
      height: NINE_SLICE_EDGE_TINY * 2,
      background: 0,
      background_nine_slice: NINE_SLICE_ROUNDED_TINY,
      background_nine_slice_from_edge: NINE_SLICE_EDGE_TINY,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: 0x88_5e5c64,
      fraction_background: 0xff_1a5fb4,
      border_thickness: 0,
    },
    ToolTip: {
      delay: 500,
      text_size: 24,
      background: 0,#x88_5e5c64,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: 0xcc_000000,
      border_thickness: 0
    },
    all_button: {
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: ALPHA_GRAY,
      hover: {
        background_nine_slice_color: ALPHA_BLACK
      },
      active: {
        background_nine_slice_color: ALPHA_GRAY
      }
    },
    app_icon_button: {
      height: 1.0,
      image_height: 1.0,
      padding: HALF_PADDING,
      border_thickness_bottom: 3,
      background_nine_slice: NINE_SLICE_ROUNDED_TOP,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: 0,
      disabled: { # fake disabled: styling the "selected" app uses
        color: 0xff_ffffff,
        background_nine_slice_color: 0x88_5e5c64,
        border_color_bottom: 0xff_3584e4
      }
    },
    dialog: {
      h_align: :center,
      v_align: :center,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: 0xee_63452c
    },
    dialog_container: {
      width: 1.0,
      fill: true,
      scroll: true,
      margin_left: PADDING,
      margin_right: PADDING,
      padding: HALF_PADDING,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: ALPHA_BLACK
    }
  }
end
