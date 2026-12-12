require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    Rails.application.load_seed
  end

  test "guest can access home" do
    get root_path

    assert_response :success
  end

  test "guest can access rules" do
    get rules_path

    assert_response :success
  end

	test "guest enters play and receives a temporary player with three starter decks" do
		assert_difference("Player.count", 1) do
		  assert_difference("Deck.count", 3) do
		    get play_path
		  end
		end

		assert_response :success

		player = Player.order(:id).last

		assert player.guest?
		assert_equal "Гость", player.name
		assert_equal player.id, session[:player_id]
		assert_equal 3, player.decks.count
		assert player.decks.all?(&:complete?)
	end

  test "guest can access decks" do
    get decks_path

    assert_response :success
  end

  test "guest sees three starter decks" do
    get decks_path

    assert_response :success

    assert_select ".deck-card", count: 3

    assert_select ".deck-card", text: /Operation „Weiß“/
    assert_select ".deck-card", text: /Second front/
    assert_select ".deck-card", text: /Західний фронт/
    assert_select ".deck-card__headquarters .catalog-card--headquarters", count: 3
    assert_select ".deck-card__count", text: "15/15", count: 3
    assert_select ".deck-card__preview-button", text: "Переглянути", count: 3
    assert_select ".deck-card__preview-dialog", count: 3
    assert_select ".deck-card__preview-item .catalog-card", count: 29
    assert_select ".deck-card__actions a", count: 0
  end

  test "guest does not create any players or decks" do
    assert_no_difference("Player.count") do
      assert_no_difference("Deck.count") do
        get decks_path
      end
    end

    assert_response :success
  end

  test "logged in player sees only their decks" do
    player = create_player(email: "player@example.com")
    StarterDecks::Create.call(player)

    other_player = create_player(email: "other@example.com")
    StarterDecks::Create.call(other_player)

    post login_path, params: {
      email: player.email,
      password: "password"
    }

    get decks_path

    assert_response :success

    assert_select ".deck-card", count: 3

    assert_select ".deck-card", text: /Operation „Weiß“/
    assert_select ".deck-card", text: /Second front/
    assert_select ".deck-card", text: /Західний фронт/
    assert_select ".deck-card__headquarters .catalog-card--headquarters", count: 3
    assert_select ".deck-card__preview-button", text: "Переглянути", count: 3
    assert_select ".deck-card__actions a", text: "Редагувати", count: 3
    assert_select ".deck-card__delete-form", count: 3
    assert_select ".deck-card__preview-dialog", count: 3
    assert_select ".deck-card__preview-item .catalog-card", count: 29
  end

  test "logged in player can access statistics" do
    player = create_player

    post login_path, params: {
      email: player.email,
      password: "password"
    }

    get statistics_path

    assert_response :success
  end
  
	test "logged in player sees only complete decks on play page" do
		player = create_player
		complete_deck = StarterDecks::Create.call(player).first

		incomplete_deck = player.decks.create!(
		  name: "Incomplete",
		  nation: complete_deck.nation,
		  headquarters_card: complete_deck.headquarters_card
		)

		post login_path, params: {
		  email: player.email,
		  password: "password"
		}

		get play_path

		assert_response :success
		assert_select ".deck-card", count: 3
		assert_select ".deck-card", text: /Operation „Weiß“/
		assert_select ".deck-card", text: /Second front/
		assert_select ".deck-card", text: /Західний фронт/
		assert_select ".deck-card", text: /Incomplete/, count: 0
	end
	
	test "guest reuses the same player and decks on repeated play page visits" do
		get play_path

		player = Player.order(:id).last
		player_id = player.id

		assert_equal 3, player.decks.count

		assert_no_difference("Player.count") do
		  assert_no_difference("Deck.count") do
		    get play_path
		  end
		end

		assert_response :success
		assert_equal player_id, session[:player_id]
		assert_equal 3, player.reload.decks.count
	end
	
  test "new guest creation removes stale guest without active games" do
    stale_guest = GuestPlayers::Create.call
    stale_guest.update!(last_seen_at: 25.hours.ago)

    get play_path

    assert_response :success

    assert_not Player.exists?(stale_guest.id)
    assert_equal 1, Player.where(guest: true).count
    assert_equal session[:player_id], Player.where(guest: true).first.id
  end

  test "new guest creation keeps stale guest with active game" do
    stale_guest = GuestPlayers::Create.call
    stale_guest.update!(last_seen_at: 25.hours.ago)

    deck = stale_guest.decks.first

		game = Game.create!(
			status: "waiting",
			last_seen_at: 10.seconds.ago
		)

    game.game_players.create!(
      player: stale_guest,
      nation: deck.nation,
      deck: deck,
      headquarters_card: deck.headquarters_card
    )

    get play_path

    assert_response :success

    assert Player.exists?(stale_guest.id)
    assert Game.exists?(game.id)
    assert_not_equal stale_guest.id, session[:player_id]
  end

	test "guest can access statistics leaderboard" do
		get statistics_path

		assert_response :success
	end

  test "guest can access settings without creating a player" do
    assert_no_difference("Player.count") do
      get settings_path
    end

    assert_response :success

    assert_select "h1", "Налаштування"
    assert_select "a[href='#{login_path}']", text: "Увійти"
    assert_select "a[href='#{register_path}']", text: "Зареєструватися"
    assert_select ".settings-links a[href='#{rules_path}'] strong",
                  text: "Правила гри"

    assert_select ".settings-links a[href='#{statistics_path}'] strong",
                  text: "Статистика"
  end

  test "registered player sees account information and logout action in settings" do
    player = create_player(
      email: "settings@example.com",
      name: "Settings Player"
    )

    post login_path, params: {
      email: player.email,
      password: "password"
    }

    get settings_path

    assert_response :success

    assert_select "strong", text: "Settings Player"
    assert_select ".settings-account__email", text: player.email
    assert_select "form[action='#{logout_path}']"
    assert_select "a[href='#{rules_path}']", text: "Правила"
    assert_select "a[href='#{statistics_path}']", text: "Статистика"
  end
end
