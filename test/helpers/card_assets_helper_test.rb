
require "test_helper"

class CardAssetsHelperTest < ActiveSupport::TestCase
  include CardAssetsHelper

  test "builds technique card image path" do
    assert_equal(
      "cards/usa/technique/usa_card_technique_m4a3e2.webp",
      card_image_path(
        nation: "usa",
        display: "card",
        type: "technique",
        code: "usa_m4a3e2"
      )
    )
  end

  test "supports unicode card codes" do
    assert_equal(
      "cards/germany/headquarters/germany_field_headquarters_operation_weiß.webp",
      card_image_path(
        nation: "germany",
        display: "field",
        type: "headquarters",
        code: "germany_headquarters_operation_weiß"
      )
    )
  end

  test "builds field border path" do
    assert_equal(
      "cards/usa/headquarters/usa_field_headquarters_border.webp",
      card_border_path(
        nation: "usa",
        display: "field",
        type: "headquarters"
      )
    )
  end

  test "builds ability border path for deck" do
    assert_equal(
      "cards/germany/technique/germany_card_technique_ability_border_deck.webp",
      card_border_path(
        nation: "germany",
        display: "deck",
        type: "technique",
        variant: "ability"
      )
    )
  end

  test "builds platoon defense border path for hand" do
    assert_equal(
      "cards/ussr/platoon/ussr_card_platoon_defense_border_hand.webp",
      card_border_path(
        nation: "ussr",
        display: "hand",
        type: "platoon",
        variant: "defense"
      )
    )
  end

  test "rejects unsupported nation" do
    assert_raises(ArgumentError) do
      card_image_path(
        nation: "unknown",
        display: "card",
        type: "technique",
        code: "unknown_tank"
      )
    end
  end

  test "rejects unsupported display" do
    assert_raises(ArgumentError) do
      card_image_path(
        nation: "usa",
        display: "deck",
        type: "technique",
        code: "usa_m4a3e2"
      )
    end
  end

  test "rejects order field images" do
    assert_raises(ArgumentError) do
      card_image_path(
        nation: "usa",
        display: "field",
        type: "order",
        code: "usa_draw_cards"
      )
    end
  end

  test "rejects invalid card codes" do
    assert_raises(ArgumentError) do
      card_image_path(
        nation: "usa",
        display: "card",
        type: "technique",
        code: "../invalid"
      )
    end
  end

  test "rejects invalid border variants" do
    assert_raises(ArgumentError) do
      card_border_path(
        nation: "usa",
        display: "field",
        type: "technique",
        variant: "attack"
      )
    end
  end
end
