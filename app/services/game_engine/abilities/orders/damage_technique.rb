
module GameEngine
  module Abilities
    module Orders
      class DamageTechnique
        CODE = "damage_technique"

        def self.description(parameters)
          damage = parameters.to_h["damage"]
          "Завдає техніці #{damage} од. шкоди" if damage.present?
        end

        def initialize(state:, ability:, player_id:, targets:)
          @state = state
          @ability = ability
          @player_id = player_id
          @targets = targets
        end

        def call
          return failure("Invalid target") unless valid_target?

          new_state = @state.deep_dup

          row, column = target_position
          target = new_state["field"][row][column]

          requested_damage = @ability["damage"].to_i
          hp_before = target["hp"]

          target_data = object_data(target, [row, column])

          source = {
            type: "order",
            code: CODE
          }

          events = []

          damage_result = GameEngine::Damage::TechniqueDamage.call(
            state: new_state,
            target: target,
            target_position: [row, column],
            damage: requested_damage,
            events: events,
            source: source
          )

          hp_after = damage_result[:hp_after]
          actual_damage = damage_result[:damage]

          events << {
            type: "damage_applied",
            source: source,
            target: target_data,
            damage: actual_damage,
            hp_before: hp_before,
            hp_after: hp_after
          }

          if hp_after.zero?
            events << {
              type: "technique_destroyed",
              source: source,
              target: target_data
            }
          end

          Result.new(
            success: true,
            state: new_state,
            events: events
          )
        end

        private

        def valid_target?
          position = target_position

          return false unless position
          return false unless GameState.valid_coordinates?(
            row: position[0],
            column: position[1]
          )

          object = @state["field"][position[0]][position[1]]

          object &&
            object["type"] == "technique" &&
            object["player_id"].to_s != @player_id.to_s
        end

        def target_position
          return unless @targets.is_a?(Array)
          return unless @targets.size == 1

          target = @targets.first

          case target
          when Array
            return unless target.size == 2
            return unless target.all? { |coordinate| coordinate.is_a?(Integer) }

            target
          when Hash
            row = target[:row] || target["row"]
            column = target[:column] || target["column"]

            return unless row.is_a?(Integer)
            return unless column.is_a?(Integer)

            [row, column]
          end
        end

        def object_data(object, position)
          {
            type: object["type"],
            player_id: object["player_id"],
            card_id: object["card_id"],
            name: object["name"],
            position: position.dup
          }
        end

        def failure(error)
          Result.new(
            success: false,
            error: error
          )
        end
      end
    end
  end
end
