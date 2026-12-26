# SPDX-License-Identifier: GPL-2.0-or-later
class_name SummerScreen
extends UiScreen
## The summer between two seasons of a career, one step after another: how
## the players have developed, who stops, who comes, and which swaps other
## teams offer. "Go on" finishes the step that is shown, "Finish the summer"
## leaves everything that is still open to the career and starts the season,
## once somebody has said yes to what the career will decide.
##
## The career is saved after every step and after every decision, so the
## game can be closed at any time and goes on with the step that is due.

const FINISH_ANSWERS: PackedStringArray = ["Finish the summer", "Not yet"]

## Set it before the screen is built.
var session: CareerSession
var steps: SummerSteps
var sheet: SummerPage
var leave: Button
var finish: Button
var next: Button


func _init(of: CareerSession = null) -> void:
	super()
	heading = "Summer"
	session = of


func build() -> void:
	steps = SummerSteps.new()
	EditorParts.put_beside_sign(_sign_holder, steps)
	add_child(PadRepeat.new())
	leave = add_footer_button("Back", back)
	finish = add_footer_button("Finish the summer", finish_summer)
	next = add_footer_button("Go on", go_on, UiTheme.PRIMARY, true)
	show_step()


func first_focus() -> Control:
	var wanted := sheet.first_focus() if sheet != null else null
	return wanted if wanted != null else next


func fit() -> void:
	if sheet != null:
		sheet.fit(is_roomy())


## Finishes the step that is shown and goes on to the next one, or to the
## season after the last one.
func go_on() -> void:
	Ui.play(&"accept")
	session.next_step(sheet.leaves_to_career())
	if session.is_summer():
		show_step()
		Ui.focus(first_focus())
	else:
		close()


## Leaves whatever is still open to the career and starts the next season.
func finish_summer() -> void:
	ask_to_finish(self, session.left_to_career(sheet.leaves_to_career()), _finish)


## Calls `finish`, after a question if something is left for the career to
## decide: `left` says what, and is "" if nothing is. The question lies over
## `screen`.
static func ask_to_finish(screen: UiScreen, left: String, finish: Callable) -> void:
	if left == "":
		finish.call()
		return
	var question := QuestionScreen.new("Finish the summer?", left, FINISH_ANSWERS)
	screen.open(question)
	question.answered.connect(func(index: int) -> void:
			if index == 0:
				finish.call())


## Shows the step that is due.
func show_step() -> void:
	if sheet != null:
		body.remove_child(sheet)
		sheet.queue_free()
	var stage := session.career.due()
	steps.stage = stage
	match stage:
		Career.Stage.RETIREMENTS:
			sheet = RetirementsPage.new(self)
		Career.Stage.NEWCOMERS:
			sheet = NewcomersPage.new(self)
		Career.Stage.OFFERS:
			sheet = OffersPage.new(self)
		_:
			sheet = DevelopmentPage.new(self)
	body.add_child(sheet)
	next.text = "Start season %d" % (session.season.number + 1) \
			if stage == Career.Stage.OFFERS else "Go on"
	refresh()
	sheet.fit(is_roomy())
	hold_presses()


## Shows the step after something has been decided: the career is saved, and
## the page shows what is left.
func decided() -> void:
	session.save()
	refresh()
	hold_presses()


func refresh() -> void:
	sheet.refresh()
	var problem := session.problem
	EditorParts.tell(hint, problem if problem != "" else sheet.hint(), problem != "")
	link_focus()


## Up and down go from the page to the buttons along the bottom and round
## again. The pages call this when what can have the focus has changed.
func link_focus() -> void:
	var buttons: Array[Control] = [leave, finish, next]
	var chain := sheet.chain()
	chain.append(next)
	Ui.link_column(chain)
	Ui.link_row(buttons, true)
	for button: Control in [leave, finish]:
		Ui.link(button, SIDE_TOP, chain[-2] if chain.size() > 1 else button)
		Ui.link(button, SIDE_BOTTOM, chain[0] if chain.size() > 1 else button)
	if chain.size() == 1:
		next.set_focus_neighbor(SIDE_TOP, ^".")
		next.set_focus_neighbor(SIDE_BOTTOM, ^".")
	sheet.link(next)
	leave.focus_next = leave.get_path_to(finish)
	finish.focus_previous = finish.get_path_to(leave)
	finish.focus_next = finish.get_path_to(next)
	next.focus_previous = next.get_path_to(finish)
	next.focus_next = next.get_path_to(chain[0] if chain.size() > 1 else leave)
	leave.focus_previous = leave.get_path_to(chain[-2] if chain.size() > 1 else next)
	if chain.size() > 1:
		chain[-2].focus_next = chain[-2].get_path_to(leave)


func _finish() -> void:
	session.advance(sheet.leaves_to_career())
	close()
