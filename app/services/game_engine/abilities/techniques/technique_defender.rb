module GameEngine
  module Abilities
    module Techniques
      class TechniqueDefender
        CODE = "technique_defender"

        PROTECTED_OBJECT_TYPE = "technique"
        PROTECTION_RANGE = 1

        DESCRIPTION =
          "Приймає урон дружньої техніки поруч."

        def self.description(_parameters = {})
          DESCRIPTION
        end
      end
    end
  end
end