-----------------------
----  ANIMATIONS   ----
-----------------------

-- Core Physics Curves
hl.curve("fast_window_spring", { type = "spring", mass = 1, stiffness = 400.0, dampening = 24.5 }) 
hl.curve("window_spring_out", { type = "spring", mass = 1, stiffness = 350.0, dampening = 29.5 }) 
hl.curve("workspace_slide", { type = "spring", mass = 1, stiffness = 380.0, dampening = 27.5 }) 
-- Critically damped spring paired with high stiffness for a rigid, zero-overshoot stop.
hl.curve("no_overshoot_spring", { type = "spring", mass = 1, stiffness = 600.0, dampening = 49.0 })
hl.curve("human_optimal_in", { type = "spring", mass = 1, stiffness = 520.0, dampening = 27.0 })
hl.curve("smooth_ease", { type = "bezier", points = { { 0.34, 1.15 }, { 0.64, 1.0 } } })

hl.config({ animations = { enabled = true } })

-- Global Speed
hl.animation({ leaf = "global", enabled = true, speed = 3.5, spring = "fast_window_spring" })

-- Workspaces
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, spring = "workspace_slide", style = "slide fade" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 3.5, spring = "workspace_slide", style = "slide top fade" })
-- Exit direction is reversed: "bottom" sends the closing workspace upward.
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 3.5, spring = "workspace_slide", style = "slide bottom fade" })

-- Windows
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.5, spring = "human_optimal_in", style = "popin 85%" })
-- Boosted speed multiplier to 4.6 to compensate for the asymptotic tail of the critically damped curve.
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.6, spring = "no_overshoot_spring" })
-- Speed tuned to 3.2 so the close settles in the same time as windowsIn (τ = 2/dampening):
-- window_spring_out (dampening 29.5) settles faster than human_optimal_in (27), so it is slowed to match.
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.2, spring = "window_spring_out", style = "popin 80%" })

-- Wobble on move/resize: spring matched to the windowsIn curve (human_optimal_in)
hl.config({
    decoration = {
        wobble = {
            enabled = true,
            stiffness = 520.0,
            damping = 27.0,
            mass = 1,
        },
    },
})

-- UI Elements & Fades
hl.animation({ leaf = "border", enabled = true, speed = 3.5, bezier = "smooth_ease" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2, bezier = "smooth_ease" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2, bezier = "smooth_ease" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "smooth_ease" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.5, bezier = "smooth_ease" })
