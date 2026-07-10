function healthScore = calculateHealth(battery, efficiency, temperature)
%CALCULATEHEALTH Compute a robot's health score from its sensor readings.
%
%   healthScore = calculateHealth(battery, efficiency, temperature)
%
%   INPUTS (all plain numbers, not arrays):
%       battery      - battery level, percent, 0 to 100 (higher = better)
%       efficiency   - efficiency, percent, 0 to 100 (higher = better)
%       temperature  - temperature, deg C, 1 to 100
%
%   OUTPUT:
%       healthScore  - a single number, roughly 0-100, higher = healthier
%
%   FORMULA (fixed by the assignment spec - do not change the weights):
%       Health Score = 0.4*Battery + 0.4*Efficiency + 0.2*(100 - Temperature)
%
%   WHY THIS FORMULA MAKES SENSE AS A WEIGHTED AVERAGE:
%       0.4 + 0.4 + 0.2 = 1.0, so this is a proper weighted average of
%       three "the higher the better" scores: Battery, Efficiency, and
%       (100 - Temperature). Flipping Temperature to (100 - Temperature)
%       is what turns "lower temperature" into "higher score contribution".
%
%   A NOTE ON THE MAXIMUM POSSIBLE SCORE:
%       Because temperature is only allowed down to 1 (never 0), the
%       best possible (100-Temperature) term is 99, not 100. So the true
%       maximum health score is 0.4(100)+0.4(100)+0.2(99) = 99.8, not
%       100. That is correct behavior, not a bug - don't "round up" to
%       100 anywhere else in the program.
%
%   AN HONEST LIMITATION (worth knowing, not worth "fixing"):
%       This formula treats "colder is always healthier" with no lower
%       limit. A real industrial robot has an optimal temperature band -
%       running too cold causes its own problems (stiff lubricant, slow
%       actuators). The assignment's formula does not model that; it is
%       a simplification, and this function implements it exactly as
%       specified rather than silently changing the physics.

    healthScore = 0.4 * battery + 0.4 * efficiency + 0.2 * (100 - temperature);

end
