module W3DHubLauncher
  # GNOME HIG Palette: https://developer.gnome.org/hig/reference/palette.html
  PALETTE = {
    blue_1: 0xff_99c1f1,
    blue_2: 0xff_62a0ea,
    blue_3: 0xff_3584e4,
    blue_4: 0xff_1c71d8,
    blue_5: 0xff_1a5fb4,

    green_1: 0xff_8ff0a4,
    green_2: 0xff_57e389,
    green_3: 0xff_33d17a,
    green_4: 0xff_2ec27e,
    green_5: 0xff_26a269,

    yellow_1: 0xff_f9f06b,
    yellow_2: 0xff_f8e45c,
    yellow_3: 0xff_f6d32d,
    yellow_4: 0xff_f5c211,
    yellow_5: 0xff_e5a50a,

    orange_1: 0xff_ffbe6f,
    orange_2: 0xff_ffa348,
    orange_3: 0xff_ff7800,
    orange_4: 0xff_e66100,
    orange_5: 0xff_c64600,

    red_1: 0xff_f66151,
    red_2: 0xff_ed333b,
    red_3: 0xff_e01b24,
    red_4: 0xff_c01c28,
    red_5: 0xff_a51d2d,

    purple_1: 0xff_dc8add,
    purple_2: 0xff_c061cb,
    purple_3: 0xff_9141ac,
    purple_4: 0xff_813d9c,
    purple_5: 0xff_613583,

    brown_1: 0xff_cdab8f,
    brown_2: 0xff_b5835a,
    brown_3: 0xff_986a44,
    brown_4: 0xff_865e3c,
    brown_5: 0xff_63452c,

    light_1: 0xff_ffffff,
    light_2: 0xff_f6f5f4,
    light_3: 0xff_deddda,
    light_4: 0xff_c0bfbc,
    light_5: 0xff_9a9996,

    dark_1: 0xff_77767b,
    dark_2: 0xff_5e5c64,
    dark_3: 0xff_3d3846,
    dark_4: 0xff_241f31,
    dark_5: 0xff_000000,
  }.freeze

  def self.palette(color, alpha = 0xff)
    return PALETTE[color] if alpha == 255

    gosu_color = Gosu::Color.new(PALETTE[color])
    gosu_color.alpha = alpha

    gosu_color.to_i
  end

  LARGE_PADDING = 40
  PADDING = 20
  HALF_PADDING = 10
  QUARTER_PADDING = 5

  ALPHA_BLACK = palette(:dark_5, 0x88)
  ALPHA_GRAY = palette(:dark_2, 0x88)
  TRANSLUCENT_GRAY = palette(:dark_3, 0xaa)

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
    color: palette(:light_1),
    background_nine_slice_color: palette(:blue_4),
    hover: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:blue_3),
    },
    active: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:blue_5)
    }
  }

  RED_BUTTON_THEME = {
    color: palette(:light_1),
    background_nine_slice_color: palette(:red_5),
    hover: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:red_3)
    },
    active: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:red_4)
    }
  }

  UPDATE_BUTTON_THEME = {
    color: palette(:light_1),
    background_nine_slice_color: palette(:orange_4),
    hover: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:orange_3)
    },
    active: {
      color: palette(:light_1),
      background_nine_slice_color: palette(:orange_5)
    }
  }

  THEME = {
    TextBlock: {
      text_static: true,
      font: FONT_REGULAR,
      text_shadow: true,
      text_shadow_color: palette(:dark_5, 0x44)
    },
    Link: {
      font: FONT_REGULAR,
      color: 0xff_bbbbbb,
      hover: {
        color: palette(:light_1)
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
      color: palette(:light_1),
      background: 0,
      padding_left: HALF_PADDING,
      padding_right: HALF_PADDING,
      border_color: 0,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: palette(:dark_2, 0x88),
      border_thickness: 0,
      hover: {
        color: palette(:light_1, 0xcc),
        background: 0,
        background_nine_slice_color: palette(:dark_2)
      },
      active: {
        color: palette(:light_1, 0x88),
        background: 0,
        background_nine_slice_color: palette(:dark_2, 0xaa)
      },
      disabled: {
        color: palette(:light_4, 0x88),
        background: 0,
        background_nine_slice_color: palette(:dark_1, 0xaa)
      }
    },
    ToggleButton: {
      height: PADDING + HALF_PADDING,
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
    },
    Menu: {
      border_thickness: 1,
      border_color: palette(:dark_5)
    },
    MenuItem: {
      text_size: 24,
      text_align: :left,
      font: FONT_REGULAR,
      background_nine_slice: NINE_SLICE_SQUARE,
      background: palette(:dark_5, 0xee),
      border_color: palette(:dark_5, 0xaa),
      hover: {
        background: palette(:dark_4, 0xee)
      },
      active: {
        background: palette(:dark_2, 0xee)
      }
    },
    Progress: {
      height: NINE_SLICE_EDGE_TINY * 2,
      background: 0,
      background_nine_slice: NINE_SLICE_ROUNDED_TINY,
      background_nine_slice_from_edge: NINE_SLICE_EDGE_TINY,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: palette(:dark_2, 0x88),
      fraction_background: palette(:blue_5),
      border_thickness: 0,
    },
    ToolTip: {
      delay: 500,
      text_size: 24,
      background: 0,#x88_5e5c64,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_mode: :stretched,
      background_nine_slice_color: palette(:dark_5, 0xcc),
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
      padding: HALF_PADDING,
      border_thickness_bottom: 3,
      background_nine_slice: NINE_SLICE_ROUNDED_TOP,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: 0,
      disabled: { # fake disabled: styling the "selected" app uses
        color: palette(:light_1),
        background_nine_slice_color: palette(:dark_2, 0x88),
        border_color_bottom: palette(:blue_3)
      }
    },
    dialog: {
      h_align: :center,
      v_align: :center,
      background_nine_slice: NINE_SLICE_ROUNDED,
      background_nine_slice_from_edge: NINE_SLICE_EDGE,
      background_nine_slice_color: palette(:brown_5, 0xee)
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
