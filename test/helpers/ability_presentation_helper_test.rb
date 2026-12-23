
require "test_helper"

class AbilityPresentationHelperTest < ActiveSupport::TestCase
  include AbilityPresentationHelper

  test "describes damage technique ability" do
    assert_equal(
      "Завдає техніці 3 од. шкоди",
      ability_description(
        code: GameEngine::Abilities::Orders::DamageTechnique::CODE,
        parameters: { "damage" => 3 }
      )
    )
  end

  test "describes draw cards ability" do
    assert_equal(
      "Добрати карт: 2",
      ability_description(
        code: GameEngine::Abilities::Orders::DrawCards::CODE,
        parameters: { "count" => 2 }
      )
    )
  end

  test "describes headquarters defender ability" do
    assert_equal(
      "Приймає урон штабу на плацдармі.",
      ability_description(
        code: GameEngine::Abilities::Techniques::HeadquartersDefender::CODE
      )
    )
  end

  test "describes technique defender ability" do
    assert_equal(
      "Приймає урон дружньої техніки поруч.",
      ability_description(
        code: GameEngine::Abilities::Techniques::TechniqueDefender::CODE
      )
    )
  end

  test "returns nil for unknown ability" do
    assert_nil(
      ability_description(
        code: "unknown_ability",
        parameters: {}
      )
    )
  end

  test "returns headquarters defender icon paths" do
    assert_equal(
      "icons/brick_wall.webp",
      ability_icon_path(
        code: "headquarters_defender",
        display: "card"
      )
    )

    assert_equal(
      "icons/brick_wall_in_circle.webp",
      ability_icon_path(
        code: "headquarters_defender",
        display: "field"
      )
    )
  end

  test "returns technique defender icon paths" do
    assert_equal(
      "icons/three_shields.webp",
      ability_icon_path(
        code: "technique_defender",
        display: "card"
      )
    )

    assert_equal(
      "icons/three_shields_in_circle.webp",
      ability_icon_path(
        code: "technique_defender",
        display: "field"
      )
    )
  end

  test "returns nil for unknown ability icon" do
    assert_nil(
      ability_icon_path(
        code: "unknown_ability",
        display: "card"
      )
    )
  end
end
