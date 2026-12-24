from focs._conditions import MinimumNumberOf
from focs._sources import LocalCandidate, Source
from focs._value_refs import CurrentTurn


def ONE_FOR_THE_TURN(condition):
    """One object matching the condition, drawn anew each turn but the same all turn; see random_pick.macros."""
    turn_factor = (CurrentTurn * CurrentTurn * 31 + CurrentTurn * 7 + Source.ID * 13) % 1013 + 1
    return MinimumNumberOf(
        number=1,
        sortkey=1.0 * (((LocalCandidate.ID % 1009 + 1) * turn_factor) % 1021),
        condition=condition,
    )
