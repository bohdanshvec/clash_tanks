module GameEngine
  module Abilities
    module Techniques
      class HeadquartersDefender
        CODE = "headquarters_defender"

        PROTECTED_OBJECT_TYPE = "headquarters"
        PROTECTION_RANGE = 1

        DESCRIPTION = "Приймає урон штабу на плацдармі."

        def self.description(_parameters = {})
          DESCRIPTION
        end
      end
    end
  end
end