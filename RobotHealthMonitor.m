%% RobotHealthMonitor.m
%
% PREDICTIVE MAINTENANCE AND HEALTH MONITORING SYSTEM FOR INDUSTRIAL ROBOTS
% --------------------------------------------------------------------------
% A menu-driven command-line program. During one inspection session you can
% enter readings for any number of robots, then analyze, visualize, and
% report on the whole fleet's health.
%
% HOW THE DATA IS STORED - SEVEN PARALLEL ARRAYS
%   Every robot's data lives at the SAME index i across seven arrays:
%       robotIDs{i}         - text ID, e.g. 'R1'              (cell array)
%       inspectionDates{i}  - text date, e.g. '07-07-2026'    (cell array)
%       temperatures(i)     - number, deg C                   (numeric array)
%       batteryLevels(i)    - number, percent                 (numeric array)
%       efficiencies(i)     - number, percent                 (numeric array)
%       healthScores(i)     - number, from calculateHealth()  (numeric array)
%       statuses{i}         - text status                     (cell array)
%   Text lists use CURLY-BRACE cell arrays {} because Octave's plain char
%   arrays cannot hold a growing list of different-length words the way a
%   plain numeric array can hold a growing list of numbers. Numeric lists
%   use ordinary round-bracket arrays ().
%
% WHY THIS FILE IS ORDERED THE WAY IT IS
%   Octave requires a function to be DEFINED before it is CALLED inside a
%   script (this was tested directly - calling a function defined later in
%   the same file raises "undefined" in Octave, even though MATLAB allows
%   it). So every function in this program is defined first, and the
%   actual runnable program - the menu loop - is the last block in the
%   file, after every function it needs already exists.
%
% Requires calculateHealth.m in the same folder.


%% ---------------- INPUT VALIDATION HELPERS ----------------

function value = getValidatedNumber(prompt, minVal, maxVal)
% Ask for a number and keep re-asking until it is a real number inside
% [minVal, maxVal]. A WHILE loop is the right tool here because we can't
% know in advance how many bad attempts a user will make - a FOR loop
% needs a known number of repeats, a WHILE loop repeats "until a
% condition is met", which is exactly this situation.
%
%   input(prompt, 's') reads the reply as TEXT, not as a number. This
%   matters: plain input(prompt) tries to evaluate whatever is typed as
%   MATLAB/Octave code, so a user typing "abc" would crash the program.
%   Reading it as text first, then converting with str2double(), means a
%   bad reply just becomes NaN instead of crashing anything.

    str = input(prompt, 's');
    value = str2double(str);
    while isnan(value) || value < minVal || value > maxVal
        fprintf('Invalid entry. Enter a number between %.0f and %.0f.\n', minVal, maxVal);
        str = input(prompt, 's');
        value = str2double(str);
    end
end

function textOut = getValidatedText(prompt)
% Ask for a line of text and keep re-asking until it is not blank.
    textOut = strtrim(input(prompt, 's'));
    while isempty(textOut)
        fprintf('This field cannot be blank.\n');
        textOut = strtrim(input(prompt, 's'));
    end
end


%% ---------------- CORE DECISION LOGIC ----------------

function status = classifyStatus(healthScore)
% Turn a numeric health score into a status word.
%
%   This is a RANGE check - "is this score between two thresholds?" -
%   so IF-ELSEIF is the correct tool. SWITCH-CASE only tests exact-value
%   matches (like "is status EXACTLY the word 'GOOD'"); it cannot test
%   "is this number greater than 60", so it would be the wrong tool here.
%
%   The order of the checks matters: we test the HIGHEST threshold
%   first. If we tested ">= 40" first, every EXCELLENT and GOOD score
%   would incorrectly stop at "WARNING" before reaching its real check.

    if healthScore >= 75
        status = 'EXCELLENT';
    elseif healthScore >= 60
        status = 'GOOD';
    elseif healthScore >= 40
        status = 'WARNING';
    else
        status = 'CRITICAL';
    end
end

function recommendation = getRecommendation(status)
% Turn a status word into a maintenance recommendation.
%
%   Status is always EXACTLY one of four fixed words - a DISCRETE value,
%   not a range - so SWITCH-CASE is the correct tool here, the mirror
%   image of the if-elseif reasoning in classifyStatus above.

    switch status
        case 'EXCELLENT'
            recommendation = 'Continue Normal Operation';
        case 'GOOD'
            recommendation = 'Routine Inspection Recommended';
        case 'WARNING'
            recommendation = 'Schedule Maintenance Soon';
        case 'CRITICAL'
            recommendation = 'Immediate Maintenance Required';
        otherwise
            recommendation = 'Unknown Status';
    end
end


%% ---------------- MENU ACTION FUNCTIONS ----------------

function [robotIDs, inspectionDates, temperatures, batteryLevels, ...
          efficiencies, healthScores, statuses] = addRobot( ...
          robotIDs, inspectionDates, temperatures, batteryLevels, ...
          efficiencies, healthScores, statuses)
% Collect one robot's readings, compute its health score and status, and
% append everything to the seven parallel arrays.
%
%   Functions do not modify the caller's variables directly - arguments
%   are passed BY VALUE. That's why this function takes all seven arrays
%   in and returns all seven arrays out: the only way the main program's
%   arrays actually grow is by reassigning them from this function's
%   output.

    fprintf('\n--- Add New Robot Data ---\n');

    dateIn = getValidatedText('Inspection Date (e.g. 07-07-2026): ');
    idIn   = getValidatedText('Robot ID: ');
    tempIn = getValidatedNumber('Temperature (1-100 C): ', 1, 100);
    battIn = getValidatedNumber('Battery Level (0-100 %): ', 0, 100);
    effIn  = getValidatedNumber('Efficiency (0-100 %): ', 0, 100);

    hScore = calculateHealth(battIn, effIn, tempIn);
    stat   = classifyStatus(hScore);

    % {end+1} grows a CELL array by one slot; (end+1) grows a NUMERIC
    % array by one slot. Same growing idea, different brackets per type.
    robotIDs{end+1}        = idIn;
    inspectionDates{end+1} = dateIn;
    temperatures(end+1)    = tempIn;
    batteryLevels(end+1)   = battIn;
    efficiencies(end+1)    = effIn;
    healthScores(end+1)    = hScore;
    statuses{end+1}        = stat;

    fprintf('\nRobot %s added. Health Score: %.1f (%s)\n', idIn, hScore, stat);
end

function analyzeAllRobots(robotIDs, temperatures, batteryLevels, efficiencies, healthScores, statuses)
% Print a full breakdown for every stored robot.
%
%   A FOR loop is the right tool here: we are visiting every element of
%   a list of KNOWN length exactly once, from 1 to n. (Compare this to
%   the WHILE loops above, which repeat an UNKNOWN number of times.)

    n = numel(robotIDs);
    if n == 0
        fprintf('\nNo robot data yet. Use option 1 to add a robot first.\n');
        return;
    end

    fprintf('\n================ ROBOT ANALYSIS ================\n');
    for i = 1:n
        % Curly braces {i} pull the actual text OUT of the cell at slot
        % i. Round brackets (i) on a cell array would instead return a
        % 1x1 cell containing that text, which fprintf's %s cannot use
        % directly.
        rec = getRecommendation(statuses{i});
        fprintf('\nRobot ID        : %s\n', robotIDs{i});
        fprintf('Temperature     : %.1f C\n', temperatures(i));
        fprintf('Battery Level   : %.1f %%\n', batteryLevels(i));
        fprintf('Efficiency      : %.1f %%\n', efficiencies(i));
        fprintf('Health Score    : %.1f\n', healthScores(i));
        fprintf('Status          : %s\n', statuses{i});
        fprintf('Recommendation  : %s\n', rec);
        fprintf('--------------------------------------------------\n');
    end
end

function displayDashboard(robotIDs, temperatures, batteryLevels, efficiencies, healthScores, statuses)
% Draw the required subplot(2,2) dashboard - temperature, battery,
% efficiency, and health score, one panel each - plus a second chart
% that depends on how many robots are currently stored:
%   more than one robot -> a health-score comparison trend line
%   exactly one robot   -> a single bar chart of that robot's 4 metrics

    n = numel(robotIDs);
    if n == 0
        fprintf('\nNo robot data yet. Use option 1 to add a robot first.\n');
        return;
    end

    x = 1:n;

    figure('Name', 'Factory Dashboard');

    subplot(2,2,1);
    bar(x, temperatures, 'FaceColor', [0.85 0.33 0.10]);
    set(gca, 'XTick', x, 'XTickLabel', robotIDs);
    xtickangle(45);
    title('Temperature (C)'); ylabel('Deg C'); ylim([0 100]);

    subplot(2,2,2);
    bar(x, batteryLevels, 'FaceColor', [0.20 0.40 0.80]);
    set(gca, 'XTick', x, 'XTickLabel', robotIDs);
    xtickangle(45);
    title('Battery Level (%)'); ylabel('Percent'); ylim([0 100]);

    subplot(2,2,3);
    bar(x, efficiencies, 'FaceColor', [0.40 0.70 0.30]);
    set(gca, 'XTick', x, 'XTickLabel', robotIDs);
    xtickangle(45);
    title('Efficiency (%)'); ylabel('Percent'); ylim([0 100]);

    subplot(2,2,4);
    % Each bar needs its OWN color depending on that robot's status, so
    % it is drawn one robot at a time inside a loop (with hold on),
    % instead of a single bar() call covering all n robots at once.
    hold on;
    for i = 1:n
        switch statuses{i}
            case 'EXCELLENT'
                barColor = [0.00 0.60 0.00];
            case 'GOOD'
                barColor = [0.30 0.60 1.00];
            case 'WARNING'
                barColor = [1.00 0.60 0.00];
            case 'CRITICAL'
                barColor = [0.85 0.00 0.00];
            otherwise
                barColor = [0.50 0.50 0.50];
        end
        bar(i, healthScores(i), 'FaceColor', barColor);
    end
    hold off;
    set(gca, 'XTick', x, 'XTickLabel', robotIDs);
    xtickangle(45);
    title('Health Score'); ylabel('Score'); ylim([0 100]);

    if n > 1
        figure('Name', 'Health Comparison Trend');
        plot(x, healthScores, '-o', 'LineWidth', 1.8);
        hold on;
        % Reference lines for the three thresholds. Plain plot() is used
        % instead of MATLAB's yline(), which Octave does not implement.
        plot([min(x) max(x)], [75 75], 'g--');
        plot([min(x) max(x)], [60 60], 'b--');
        plot([min(x) max(x)], [40 40], 'r--');
        hold off;
        set(gca, 'XTick', x, 'XTickLabel', robotIDs);
        xtickangle(45);
        title('Health Score Comparison Trend'); ylabel('Health Score'); grid on;
    else
        figure('Name', 'Single Robot Performance');
        metrics = [temperatures(1), batteryLevels(1), efficiencies(1), healthScores(1)];
        metricLabels = {'Temperature', 'Battery', 'Efficiency', 'Health Score'};
        bar(metrics, 'FaceColor', [0.40 0.20 0.60]);
        set(gca, 'XTick', 1:4, 'XTickLabel', metricLabels);
        title(sprintf('Single Robot Performance Analysis: %s', robotIDs{1}));
        ylabel('Value'); ylim([0 100]);
    end
end

function generateFactorySummary(robotIDs, inspectionDates, temperatures, batteryLevels, efficiencies, healthScores, statuses)
% Compute fleet-wide statistics, print them, and hand off to saveReport()
% to write the same information to RobotReport.txt.

    n = numel(robotIDs);
    if n == 0
        fprintf('\nNo robot data yet. Use option 1 to add a robot first.\n');
        return;
    end

    % strcmp() compares whole pieces of text for equality. It is used
    % here instead of == because == on char arrays compares character by
    % character, not whole-word equality, and errors on mismatched
    % lengths - strcmp(statuses, 'GOOD') correctly checks every cell in
    % one call and returns a logical array the same size as statuses.
    numExcellent = sum(strcmp(statuses, 'EXCELLENT'));
    numGood      = sum(strcmp(statuses, 'GOOD'));
    numWarning   = sum(strcmp(statuses, 'WARNING'));
    numCritical  = sum(strcmp(statuses, 'CRITICAL'));
    avgHealth    = mean(healthScores);

    % min() can return both the smallest value AND its position in one
    % call. That position tells us which robot is "most critical". On a
    % tie, min() returns the FIRST matching index, which is used here as
    % the tie-break rule.
    [~, worstIdx] = min(healthScores);
    worstRobot = robotIDs{worstIdx};
    worstScore = healthScores(worstIdx);

    reportDate = inspectionDates{end};

    fprintf('\n================ FACTORY SUMMARY ================\n');
    fprintf('Inspection Date         : %s\n', reportDate);
    fprintf('Total Robots            : %d\n', n);
    fprintf('Excellent               : %d\n', numExcellent);
    fprintf('Good                    : %d\n', numGood);
    fprintf('Warning                 : %d\n', numWarning);
    fprintf('Critical                : %d\n', numCritical);
    fprintf('Average Factory Health  : %.1f\n', avgHealth);
    fprintf('Most Critical Robot     : %s (Score: %.1f)\n', worstRobot, worstScore);
    fprintf('==================================================\n');

    saveReport(robotIDs, temperatures, batteryLevels, efficiencies, healthScores, statuses, ...
        reportDate, n, numExcellent, numGood, numWarning, numCritical, avgHealth, worstRobot, worstScore);
end

function saveReport(robotIDs, temperatures, batteryLevels, efficiencies, healthScores, statuses, ...
    reportDate, n, numExcellent, numGood, numWarning, numCritical, avgHealth, worstRobot, worstScore)
% Write the same per-robot detail and summary stats to RobotReport.txt.
%
%   fopen(...,'w') OVERWRITES the file fresh every time this runs, so the
%   report always reflects only the CURRENT session - it never silently
%   accumulates old runs on top of each other.

    fid = fopen('RobotReport.txt', 'w');
    if fid == -1
        fprintf('Warning: could not open RobotReport.txt for writing.\n');
        return;
    end

    fprintf(fid, 'FACTORY ROBOT HEALTH REPORT\n');
    fprintf(fid, '===========================\n');
    fprintf(fid, 'Inspection Date: %s\n\n', reportDate);

    fprintf(fid, 'PER-ROBOT ANALYSIS\n');
    fprintf(fid, '-------------------\n');
    for i = 1:n
        rec = getRecommendation(statuses{i});
        fprintf(fid, 'Robot ID        : %s\n', robotIDs{i});
        fprintf(fid, 'Temperature     : %.1f C\n', temperatures(i));
        fprintf(fid, 'Battery Level   : %.1f %%\n', batteryLevels(i));
        fprintf(fid, 'Efficiency      : %.1f %%\n', efficiencies(i));
        fprintf(fid, 'Health Score    : %.1f\n', healthScores(i));
        fprintf(fid, 'Status          : %s\n', statuses{i});
        fprintf(fid, 'Recommendation  : %s\n\n', rec);
    end

    fprintf(fid, 'FACTORY SUMMARY\n');
    fprintf(fid, '---------------\n');
    fprintf(fid, 'Total Robots            : %d\n', n);
    fprintf(fid, 'Excellent               : %d\n', numExcellent);
    fprintf(fid, 'Good                    : %d\n', numGood);
    fprintf(fid, 'Warning                 : %d\n', numWarning);
    fprintf(fid, 'Critical                : %d\n', numCritical);
    fprintf(fid, 'Average Factory Health  : %.1f\n', avgHealth);
    fprintf(fid, 'Most Critical Robot     : %s (Score: %.1f)\n', worstRobot, worstScore);

    fclose(fid);
    fprintf('\nReport saved to RobotReport.txt\n');
end


%% ================ MAIN PROGRAM ================
% Everything above this line is a function definition. Nothing has run
% yet. Execution actually begins here, with every function it needs
% already defined and ready to call.

clear;
clc;
close all;

robotIDs        = {};
inspectionDates = {};
temperatures    = [];
batteryLevels   = [];
efficiencies    = [];
healthScores    = [];
statuses        = {};

fprintf('====================================================\n');
fprintf(' PREDICTIVE MAINTENANCE & HEALTH MONITORING SYSTEM\n');
fprintf(' Industrial Robot Fleet - Smart Factory Edition\n');
fprintf('====================================================\n');

exitFlag = false;

while ~exitFlag

    fprintf('\n----------------- MAIN MENU -----------------\n');
    fprintf('1. Add New Robot Data\n');
    fprintf('2. Analyze All Robots\n');
    fprintf('3. Display Factory Dashboard\n');
    fprintf('4. Generate Factory Summary\n');
    fprintf('5. Reset Current Inspection Data\n');
    fprintf('6. Exit Program\n');
    fprintf('----------------------------------------------\n');

    choiceStr = input('Enter your choice (1-6): ', 's');
    choice = str2double(choiceStr);

    % Menu routing is a DISCRETE choice among six fixed numbers - the
    % same "exact match" situation as getRecommendation() above - so
    % switch-case is the natural tool.
    switch choice

        case 1
            [robotIDs, inspectionDates, temperatures, batteryLevels, ...
             efficiencies, healthScores, statuses] = addRobot( ...
                robotIDs, inspectionDates, temperatures, batteryLevels, ...
                efficiencies, healthScores, statuses);

        case 2
            analyzeAllRobots(robotIDs, temperatures, batteryLevels, ...
                efficiencies, healthScores, statuses);

        case 3
            displayDashboard(robotIDs, temperatures, batteryLevels, ...
                efficiencies, healthScores, statuses);

        case 4
            generateFactorySummary(robotIDs, inspectionDates, temperatures, ...
                batteryLevels, efficiencies, healthScores, statuses);

        case 5
            confirmStr = input('This clears all current session data. Type Y to confirm: ', 's');
            if strcmpi(strtrim(confirmStr), 'Y')
                robotIDs        = {};
                inspectionDates = {};
                temperatures    = [];
                batteryLevels   = [];
                efficiencies    = [];
                healthScores    = [];
                statuses        = {};
                fprintf('Session data cleared.\n');
            else
                fprintf('Reset cancelled.\n');
            end

        case 6
            fprintf('Exiting Predictive Maintenance System. Goodbye.\n');
            exitFlag = true;

        otherwise
            fprintf('Invalid choice. Enter a number from 1 to 6.\n');

    end

end
