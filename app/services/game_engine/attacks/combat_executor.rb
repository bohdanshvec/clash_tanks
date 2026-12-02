module GameEngine
  module Attacks
    class CombatExecutor
      def self.call(state:, attacker_position:, target_position:, scenario:)
        new(
          state: state,
          attacker_position: attacker_position,
          target_position: target_position,
          scenario: scenario
        ).call
      end

      def initialize(state:, attacker_position:, target_position:, scenario:)
        @state = state
        @attacker_position = attacker_position
        @target_position = target_position
        @scenario = scenario
        @events = []
      end

      def call
        attacker = object_at(@attacker_position)
        target = object_at(@target_position)

        case @scenario
        when :ranged
          execute_ranged_combat(attacker, target)
        when :normal
          execute_normal_combat(attacker, target)
        when :ptsau_first
          execute_ptsau_first_combat(attacker, target)
        else
          raise ArgumentError, "Unknown combat scenario: #{@scenario.inspect}"
        end

        {
          attacker: attacker,
          target: target,
          events: @events
        }
      end

      private

      def execute_ranged_combat(attacker, target)
        perform_shot(
          attacker,
          target,
          @attacker_position,
          @target_position
        )
      end

      def execute_normal_combat(attacker, target)
        perform_shot(
          attacker,
          target,
          @attacker_position,
          @target_position
        )

        return if target["hp"] <= 0

        counterattack
      end

      def execute_ptsau_first_combat(attacker, target)
        counterattack

        return if attacker["hp"] <= 0

        perform_shot(
          attacker,
          target,
          @attacker_position,
          @target_position
        )
      end

      def perform_shot(
        attacker,
        target,
        attacker_position,
        target_position,
        counterattack: false
      )
        source_data = object_data(attacker, attacker_position)
        target_data = object_data(target, target_position)

        @events << {
          type: counterattack ? "counterattack_fired" : "shot_fired",
          attacker: source_data,
          target: target_data
        }

        damage = firepower_for_shot(attacker)

        hp_before = target["hp"]

        actual_damage = apply_shot_damage(
          target,
          damage,
          target_position,
          source: {
            type: counterattack ? "counterattack" : "shot",
            attacker: source_data
          }
        )

        @events << {
          type: "damage_applied",
          source: {
            type: counterattack ? "counterattack" : "shot",
            attacker: source_data
          },
          target: target_data,
          damage: actual_damage,
          hp_before: hp_before,
          hp_after: target["hp"]
        }

        if target["type"] == "technique" && target["hp"] <= 0
          @events << {
            type: "technique_destroyed",
            target: object_data(target, target_position)
          }
        end
      end

      def firepower_for_shot(attacker)
        if attacker["type"] == "headquarters"
          HeadquartersCombat.firepower_for_shot(
            state: @state,
            headquarters: attacker,
            events: @events
          )
        else
          attacker["firepower"]
        end
      end

      def apply_shot_damage(target, damage, target_position, source:)
        if target["type"] == "headquarters"
          hp_before = target["hp"]

          HeadquartersCombat.apply_damage(
            state: @state,
            headquarters: target,
            damage: damage,
            events: @events
          )

          return hp_before - target["hp"]
        end

        result = GameEngine::Damage::TechniqueDamage.call(
          state: @state,
          target: target,
          target_position: target_position,
          damage: damage,
          events: @events,
          source: source
        )

        result[:damage]
      end

      def counterattack
        attacker = object_at(@attacker_position)
        defender = object_at(@target_position)

        return unless attacker
        return unless defender

        return unless Rules::Counterattack.allowed?(
          attacker: attacker,
          defender: defender,
          attacker_position: @attacker_position,
          defender_position: @target_position
        )

        defender["has_counterattacked"] = true

        perform_shot(
          defender,
          attacker,
          @target_position,
          @attacker_position,
          counterattack: true
        )
      end

      def object_at(position)
        @state["field"][position[0]][position[1]]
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
    end
  end
end

