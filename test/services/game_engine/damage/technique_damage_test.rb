
require "test_helper"

class GameEngine::Damage::TechniqueDamageTest < ActiveSupport::TestCase
  PLAYER_ID = 1
  OPPONENT_ID = 2

  TARGET_POSITION = [1, 2].freeze

  ADJACENT_POSITIONS = [
    [0, 1], [0, 2], [0, 3],
    [1, 1],          [1, 3],
    [2, 1], [2, 2], [2, 3]
  ].freeze

  setup do
    @state = build_state

    add_technique(
      position: TARGET_POSITION,
      player_id: OPPONENT_ID,
      hp: 10,
      card_id: 200
    )
  end

  test "redirects damage to allied defender in all eight adjacent cells" do
    ADJACENT_POSITIONS.each do |position|
      @state = build_state

      add_technique(
        position: TARGET_POSITION,
        player_id: OPPONENT_ID,
        hp: 10,
        card_id: 200
      )

      add_technique(
        position: position,
        player_id: OPPONENT_ID,
        hp: 8,
        card_id: 100,
        abilities: [technique_defender_ability]
      )

      result, = apply_damage(3)

      assert_equal 10, @state["field"][1][2]["hp"],
        "Target should be protected from defender at #{position.inspect}"

      assert_equal 5, @state["field"][position[0]][position[1]]["hp"],
        "Defender at #{position.inspect} should receive the damage"

      assert_equal 0, result[:damage]
      assert_equal 10, result[:hp_before]
      assert_equal 10, result[:hp_after]
    end
  end

  test "enemy, distant and non-defender techniques do not protect target" do
    add_technique(
      position: [0, 2],
      player_id: PLAYER_ID,
      hp: 10,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [1, 3],
      player_id: OPPONENT_ID,
      hp: 10,
      card_id: 102
    )

    add_technique(
      position: [0, 0],
      player_id: OPPONENT_ID,
      hp: 10,
      card_id: 103,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [2, 2],
      player_id: OPPONENT_ID,
      hp: 10,
      card_id: 104,
      abilities: [
        { "code" => "headquarters_defender" }
      ]
    )

    result, = apply_damage(3)

    assert_equal 7, @state["field"][1][2]["hp"]
    assert_equal 3, result[:damage]

    assert_equal 10, @state["field"][0][2]["hp"]
    assert_equal 10, @state["field"][1][3]["hp"]
    assert_equal 10, @state["field"][0][0]["hp"]
    assert_equal 10, @state["field"][2][2]["hp"]
  end

  test "technique cannot protect itself" do
    @state["field"][1][2]["abilities"] = [
      technique_defender_ability
    ]

    result, = apply_damage(3)

    assert_equal 7, @state["field"][1][2]["hp"]
    assert_equal 3, result[:damage]
  end

  test "selects defender by hp, distance and stable coordinates" do
    add_technique(
      position: [0, 2],
      player_id: OPPONENT_ID,
      hp: 8,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [2, 2],
      player_id: OPPONENT_ID,
      hp: 8,
      card_id: 102,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [0, 1],
      player_id: OPPONENT_ID,
      hp: 8,
      card_id: 103,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [1, 1],
      player_id: OPPONENT_ID,
      hp: 7,
      card_id: 104,
      abilities: [technique_defender_ability]
    )

    apply_damage(3)

    # [0, 2] и [2, 2] имеют одинаковые HP и расстояние.
    # По координатам первым выбирается [0, 2].
    assert_equal 5, @state["field"][0][2]["hp"]

    assert_equal 8, @state["field"][2][2]["hp"]
    assert_equal 8, @state["field"][0][1]["hp"]
    assert_equal 7, @state["field"][1][1]["hp"]
  end

  test "destroys defender and redirects remaining damage to target" do
    add_technique(
      position: [0, 1],
      player_id: OPPONENT_ID,
      hp: 2,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    events = []
    result, = apply_damage(5, events: events)

    assert_equal 7, @state["field"][1][2]["hp"]
    assert_equal 3, result[:damage]
    assert_equal 10, result[:hp_before]
    assert_equal 7, result[:hp_after]

    assert_nil @state["field"][0][1]

    graveyard = @state["players"][OPPONENT_ID.to_s]["graveyard"]

    assert_equal 1, graveyard.size
    assert_equal 101, graveyard.first["card_id"]
    assert_equal 0, graveyard.first["hp"]

    assert_equal(
      %w[technique_damaged technique_destroyed],
      events.map { |event| event[:type] }
    )

    assert_equal 2, events.first[:damage]
    assert_equal 2, events.first[:hp_before]
    assert_equal 0, events.first[:hp_after]

    assert_equal [0, 1], events.first.dig(:technique, :position)
    assert_equal(
      { type: "shot", attacker: { player_id: PLAYER_ID } },
      events.first[:source]
    )
  end

  test "cascades damage through multiple defenders in priority order" do
    add_technique(
      position: [0, 1],
      player_id: OPPONENT_ID,
      hp: 3,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [0, 2],
      player_id: OPPONENT_ID,
      hp: 5,
      card_id: 102,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [0, 3],
      player_id: OPPONENT_ID,
      hp: 4,
      card_id: 103,
      abilities: [technique_defender_ability]
    )

    events = []
    result, = apply_damage(10, events: events)

    # Защитники принимают урон по приоритету HP:
    # 5 HP -> 4 HP -> 3 HP.

    assert_nil @state["field"][0][2]
    assert_nil @state["field"][0][3]

    assert_equal 2, @state["field"][0][1]["hp"]

    # Первоначальная цель не получает урон.
    assert_equal 10, @state["field"][1][2]["hp"]

    assert_equal 0, result[:damage]
    assert_equal 10, result[:hp_before]
    assert_equal 10, result[:hp_after]

    graveyard = @state["players"][OPPONENT_ID.to_s]["graveyard"]

    assert_equal [102, 103], graveyard.map { |card| card["card_id"] }

    assert_equal(
      %w[
        technique_damaged
        technique_destroyed
        technique_damaged
        technique_destroyed
        technique_damaged
      ],
      events.map { |event| event[:type] }
    )

    assert_equal [5, 4, 1], events.select {
      |event| event[:type] == "technique_damaged"
    }.map { |event| event[:damage] }
  end

  test "remaining damage reaches target after all defenders are destroyed" do
    add_technique(
      position: [0, 1],
      player_id: OPPONENT_ID,
      hp: 2,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    add_technique(
      position: [0, 2],
      player_id: OPPONENT_ID,
      hp: 3,
      card_id: 102,
      abilities: [technique_defender_ability]
    )

    events = []
    result, = apply_damage(8, events: events)

    # Первый защитник принимает 3 урона,
    # второй принимает оставшиеся 2.
    assert_nil @state["field"][0][2]
    assert_nil @state["field"][0][1]

    # Оставшиеся 3 единицы урона получает цель.
    assert_equal 7, @state["field"][1][2]["hp"]

    assert_equal 3, result[:damage]
    assert_equal 10, result[:hp_before]
    assert_equal 7, result[:hp_after]

    graveyard = @state["players"][OPPONENT_ID.to_s]["graveyard"]

    assert_equal [102, 101], graveyard.map { |card| card["card_id"] }

    assert_equal(
      %w[
        technique_damaged
        technique_destroyed
        technique_damaged
        technique_destroyed
      ],
      events.map { |event| event[:type] }
    )

    damage_events = events.select { |event| event[:type] == "technique_damaged" }

    assert_equal [3, 2], damage_events.map { |event| event[:damage] }
  end

  test "does not modify original state when caller passes a copy" do
    add_technique(
      position: [0, 1],
      player_id: OPPONENT_ID,
      hp: 8,
      card_id: 101,
      abilities: [technique_defender_ability]
    )

    original_state = @state.deep_dup
    copied_state = @state.deep_dup

    target = copied_state["field"][1][2]
    events = []

    GameEngine::Damage::TechniqueDamage.call(
      state: copied_state,
      target: target,
      target_position: TARGET_POSITION,
      damage: 3,
      events: events,
      source: { type: "shot", attacker: { player_id: PLAYER_ID } }
    )

    assert_equal original_state, @state
  end

  private

  def build_state
    GameEngine::GameState.initial(
      current_player_id: PLAYER_ID,
      participants: [
        headquarters_participant(player_id: PLAYER_ID, nation_id: 10),
        headquarters_participant(player_id: OPPONENT_ID, nation_id: 20)
      ]
    )
  end

  def technique_defender_ability
    { "code" => "technique_defender" }
  end

  def add_technique(
    position:,
    player_id:,
    hp:,
    card_id:,
    abilities: []
  )
    row, column = position

    @state["field"][row][column] = {
      "type" => "technique",
      "card_id" => card_id,
      "player_id" => player_id,
      "name" => "Test Technique",
      "technique_type" => "medium_tank",
      "hp" => hp,
      "firepower" => 3,
      "fuel" => 2,
      "attack_range" => 1,
      "movement_count" => 1,
      "movement_type" => "diagonal",
      "has_attacked" => false,
      "has_counterattacked" => false,
      "abilities" => abilities
    }
  end

  def apply_damage(damage, events: [])
    target = @state["field"][1][2]

    result = GameEngine::Damage::TechniqueDamage.call(
      state: @state,
      target: target,
      target_position: TARGET_POSITION,
      damage: damage,
      events: events,
      source: {
        type: "shot",
        attacker: { player_id: PLAYER_ID }
      }
    )

    [result, events]
  end
end
