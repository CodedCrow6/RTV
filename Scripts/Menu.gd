extends Control


var gameData = preload("res://Resources/GameData.tres")
var audioLibrary = preload("res://Resources/AudioLibrary.tres")
var audioInstance2D = preload("res://Resources/AudioInstance2D.tscn")


@onready var main = $Main
@onready var modes = $Modes
@onready var settings = $Settings
@onready var about = $About


@onready var newButton: Button = $Main / Buttons / New
@onready var loadButton: Button = $Main / Buttons / Load
@onready var tutorialButton: Button = $Main / Buttons / Tutorial
@onready var settingsButton: Button = $Main / Buttons / Settings
@onready var aboutButton: Button = $Main / Buttons / About
@onready var quitButton: Button = $Main / Buttons / Quit


@onready var standard: Panel = $Modes / Difficulty / Standard
@onready var darkness: Panel = $Modes / Difficulty / Darkness
@onready var ironman: Panel = $Modes / Difficulty / Ironman
@onready var dynamic: Panel = $Modes / Season / Dynamic
@onready var summer: Panel = $Modes / Season / Summer
@onready var winter: Panel = $Modes / Season / Winter


@onready var music = $Audio
@onready var musicOffButton = $Music / Buttons / Music_Off
@onready var musicOnButton = $Music / Buttons / Music_On


@onready var blocker = $Blocker

func _ready():

    get_tree().paused = false


    Engine.max_fps = 120


    Simulation.simulate = false


    gameData.Reset()
    gameData.menu = true


    Loader.FadeOut()
    Loader.ShowCursor()


    if !Loader.ValidateID():
        main.show()
        Loader.FormatAll()
        Loader.CreateValidator()
        tutorialButton.modulate = Color.GREEN
    else:
        main.show()
        tutorialButton.modulate = Color.WHITE


    if Loader.ValidateShelter() == "":
        loadButton.disabled = true
    else:
        loadButton.disabled = false


    blocker.mouse_filter = MOUSE_FILTER_IGNORE



func _on_new_pressed():
    modes.show()
    main.hide()
    PlayClick()

func _on_load_pressed():
    Loader.LoadScene(Loader.ValidateShelter())
    PlayClick()


    DeactivateButtons()
    blocker.mouse_filter = MOUSE_FILTER_STOP

func _on_tutorial_pressed():
    Loader.LoadScene("Tutorial")
    PlayClick()


    blocker.mouse_filter = MOUSE_FILTER_STOP

func _on_settings_pressed():
    settings.show()
    main.hide()
    PlayClick()

func _on_about_pressed():
    about.show()
    main.hide()
    PlayClick()

func _on_quit_pressed():
    Loader.Quit()
    PlayClick()


    DeactivateButtons()
    blocker.mouse_filter = MOUSE_FILTER_STOP



func _on_modes_enter_pressed():

    var difficulty = 1
    var season = 1


    if standard.chosen:
        difficulty = 1


    if summer.chosen:
        season = 1
    elif winter.chosen:
        season = 2


    Loader.NewGame(difficulty, season)
    Loader.LoadScene("Cabin")


    blocker.mouse_filter = MOUSE_FILTER_STOP
    DeactivateButtons()
    PlayClick()



func _on_modes_return_pressed():
    main.show()
    modes.hide()
    PlayClick()

func _on_settings_return_pressed():
    main.show()
    settings.hide()
    PlayClick()

func _on_about_return_pressed() -> void :
    main.show()
    about.hide()
    PlayClick()



func _on_music_off_pressed():
    music.stream_paused = true
    PlayClick()

func _on_music_on_pressed():
    music.stream_paused = false
    PlayClick()



func DeactivateButtons():
    newButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
    loadButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tutorialButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
    settingsButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
    aboutButton.mouse_filter = Control.MOUSE_FILTER_IGNORE
    quitButton.mouse_filter = Control.MOUSE_FILTER_IGNORE



func PlayClick():
    var audio = audioInstance2D.instantiate()
    add_child(audio)
    audio.PlayInstance(audioLibrary.UIClick)
