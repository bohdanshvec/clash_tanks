module GameEngine
  module Damage
    class TechniqueDamage
      def self.call(
        state:,
        target:,
        target_position:,
        damage:,
        events:,
        source:
      )
        new(
          state: state,
          target: target,
          target_position: target_position,
          damage: damage,
          events: events,
          source: source
        ).call
      end

      def initialize(
        state:,
        target:,
        target_position:,
        damage:,
        events:,
        source:
      )
        @state = state
        @target = target
        @target_position = target_position
        @damage = damage.to_i
        @events = events
        @source = source
      end

      def call
        target_hp_before = @target["hp"].to_i

        return {
          damage: 0,
          hp_before: target_hp_before,
          hp_after: target_hp_before
        } if @damage <= 0

        remaining_damage = @damage

        defenders = GameEngine::Abilities::Techniques::ProtectionResolver.call(
          state: @state,
          target: @target,
          target_position: @target_position
        )

        defenders.each do |defender|
          break if remaining_damage <= 0

          technique = defender[:technique]
          defender_hp = technique["hp"].to_i

          next if defender_hp <= 0

          absorbed_damage = [
            remaining_damage,
            defender_hp
          ].min

          next if absorbed_damage <= 0

          damage_defender(defender, absorbed_damage)

          remaining_damage -= absorbed_damage
        end

        @target["hp"] = [
          target_hp_before - remaining_damage,
          0
        ].max

        destroy_technique(
          @target,
          @target_position
        ) if @target["hp"] <= 0

        {
          damage: target_hp_before - @target["hp"],
          hp_before: target_hp_before,
          hp_after: @target["hp"]
        }
      end

      private

      def damage_defender(defender, damage)
        technique = defender[:technique]

        hp_before = technique["hp"].to_i
        technique["hp"] = [hp_before - damage, 0].max

        position = [
          defender[:row],
          defender[:column]
        ]

        @events << {
          type: "technique_damaged",
          technique: object_data(technique, position),
          damage: hp_before - technique["hp"],
          hp_before: hp_before,
          hp_after: technique["hp"],
          source: @source
        }

        return unless technique["hp"] <= 0

        @events << {
          type: "technique_destroyed",
          technique: object_data(technique, position),
          source: @source
        }

        destroy_technique(technique, position)
      end

      def destroy_technique(technique, position)
        player = @state["players"][technique["player_id"].to_s]

        player["graveyard"] << technique.deep_dup

        @state["field"][position[0]][position[1]] = nil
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