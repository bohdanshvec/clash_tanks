module GameEngine
  module Abilities
    module Techniques
      class ProtectionResolver
        ABILITY_CLASSES = [
          HeadquartersDefender,
          TechniqueDefender
        ].freeze

        def self.call(state:, target:, target_position:)
          new(
            state: state,
            target: target,
            target_position: target_position
          ).call
        end

        def initialize(state:, target:, target_position:)
          @state = state
          @target = target
          @target_position = target_position
        end

        def call
          ability_class = ABILITY_CLASSES.find do |klass|
            klass::PROTECTED_OBJECT_TYPE == @target["type"]
          end

          return [] unless ability_class

          target_row, target_column = @target_position
          range = ability_class::PROTECTION_RANGE

          defenders = []

          @state["field"].each_with_index do |row, row_index|
            row.each_with_index do |object, column_index|
              next unless object
              next unless object["type"] == "technique"

              next if row_index == target_row &&
                      column_index == target_column

              next unless object["player_id"].to_s ==
                          @target["player_id"].to_s

              next unless has_ability?(object, ability_class::CODE)

              row_distance = (row_index - target_row).abs
              column_distance = (column_index - target_column).abs

              next unless row_distance <= range &&
                          column_distance <= range

              defenders << {
                technique: object,
                row: row_index,
                column: column_index,
                distance: row_distance + column_distance
              }
            end
          end

          defenders.sort_by do |defender|
            [
              -defender[:technique]["hp"].to_i,
              defender[:distance],
              defender[:row],
              defender[:column]
            ]
          end
        end

        private

        def has_ability?(technique, ability_code)
          Array(technique["abilities"]).any? do |ability|
            ability["code"] == ability_code
          end
        end
      end
    end
  end
end