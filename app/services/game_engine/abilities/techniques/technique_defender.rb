module GameEngine
  module Abilities
    module Techniques
      class TechniqueDefender
        CODE = "technique_defender"

        PROTECTED_OBJECT_TYPE = "technique"
        PROTECTION_RANGE = 1

        DESCRIPTION =
          "Приймає на себе шкоду, яку отримує дружня техніка в сусідній клітині."

        def self.description(_parameters = {})
          DESCRIPTION
        end
      end
    end
  end
end