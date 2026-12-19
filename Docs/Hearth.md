# A seat by the fire

Choose **Workshop → Hickory House**. Try **Stoke fire** or hold Shift and stir inside the fireplace. The tool follows the point where it touches the coals. A plow in the foreground can keep working outside the hearth.

The simulation transports heat and air on a 100 × 60 grid at 45 fixed updates per second. Hot air rises, heat spreads and dissipates, and stirring disturbs the flow at the tip of the poker. Up to 84 sparks can be in flight at once. The fire is a visual simulation and has no relationship to the Mac’s temperature.

- **Hearth** controls the corner, width, margin, brickwork, knit stockings and two strands of evergreen and bulbs.
- **Fire** controls the burn rate, draft, cross breeze, cooling, spark rate, flame color and brightness. The poker has a separate strength and off switch.
- **Sound** is off by default. Turn on **Fire sounds** and apply to the desktop to hear the synthesized crackling. The mixer follows the fuel level, responds to stirring and stops when you switch off power, silence the sound or remove the fireplace. The Workshop, still previews, agent previews and screen saver are silent. No pack can change your sound settings.

## Make a cooler flame

```sh
lights preview midnight.png --pack hickory-house --at 5 \
  hearthSide Left hearthWidth 250 fireColor '#359DEE' \
  fireFuel 1.2 fireDraft 1.4 fireSparks 22
```

This creates one new file. To try the look with an agent, use [the local MCP server](MCP.md) and ask for a preview with the same fields. Existing settings are preserved until an edit is explicitly applied.
