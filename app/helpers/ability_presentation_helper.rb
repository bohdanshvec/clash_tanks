
module AbilityPresentationHelper
  ABILITY_ICON_PATHS = {
    "headquarters_defender" => {
      "card" => "icons/brick_wall.webp",
      "field" => "icons/brick_wall_in_circle.webp"
    },
    "technique_defender" => {
      "card" => "icons/three_shields.webp",
      "field" => "icons/three_shields_in_circle.webp"
    }
  }.freeze

  ABILITY_DESCRIPTION_CLASSES = {
    GameEngine::Abilities::Orders::DamageTechnique::CODE =>
      GameEngine::Abilities::Orders::DamageTechnique,

    GameEngine::Abilities::Orders::DrawCards::CODE =>
      GameEngine::Abilities::Orders::DrawCards,

    GameEngine::Abilities::Techniques::HeadquartersDefender::CODE =>
      GameEngine::Abilities::Techniques::HeadquartersDefender,

    GameEngine::Abilities::Techniques::TechniqueDefender::CODE =>
      GameEngine::Abilities::Techniques::TechniqueDefender
  }.freeze

  def ability_description(code:, parameters: {})
    description_class = ABILITY_DESCRIPTION_CLASSES[code.to_s]

    description_class&.description(parameters)
  end

  def ability_icon_path(code:, display:)
    ABILITY_ICON_PATHS.dig(
      code.to_s,
      display.to_s
    )
  end
end
