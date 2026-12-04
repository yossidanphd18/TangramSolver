clear; clc; close all;

resultsTable = load('ODS_Rev2_JoinedTable2AndTable3_50_puzzles.mat');
resultsTable = resultsTable.resultsTable;

[SummaryTable] = prepareShortSummaryTable(resultsTable);

analysisPath = './';

table_txt_filename = 'ODS_Rev2_FinalSummary_50puzzles_3.txt';
table_mat_filename = 'ODS_Rev2_FinalSummary_50puzzles_3.mat';

saveTableAsTxtPath = fullfile(analysisPath, table_txt_filename);
saveTableAsMatPath = fullfile(analysisPath, table_mat_filename);

saveTableToFiles(SummaryTable, saveTableAsTxtPath, saveTableAsMatPath);

function [SummaryTable] = prepareShortSummaryTable(resultsTable)
    % Assuming your table is already loaded in workspace as: resultsTable
    % It has columns: ID, Name, Seed, NumOptions, SolverGA, SolverSA, SolverMISOCP
    
    solvers = {'SolverGA', 'SolverSA', 'SolverMISOCP'};
    numSolvers = length(solvers);
    
    % Unique puzzle names (assuming 3 rows per puzzle name corresponding to the 3 seeds)
    uniqueNames = unique(resultsTable.Name, 'stable');
    numPuzzles = length(uniqueNames);
    
    % Initialize results storage matrices
    success0 = zeros(numSolvers, 1);
    success1 = zeros(numSolvers, 1);
    success2 = zeros(numSolvers, 1);
    success3 = zeros(numSolvers, 1);
    binnedCounts = zeros(numSolvers, 5); % Columns: [<5m, 5-10m, 10-15m, 15-30m, >30m]
    
    for s = 1:numSolvers
        solverName = solvers{s};
        solverData = resultsTable.(solverName);
        
        puzzlesSucceeded0 = 0;
        puzzlesSucceeded1 = 0;
        puzzlesSucceeded2 = 0;
        puzzlesSucceeded3 = 0;
        avgRuntimes = zeros(numPuzzles, 1);
        
        for p = 1:numPuzzles
            % Find rows corresponding to this puzzle name
            idx = strcmp(resultsTable.Name, uniqueNames{p});
            puzRows = solverData(idx);
            
            runTimes = zeros(3, 1);
            runSuccess = false(3, 1);
            
            for r = 1:3
                str = puzRows{r};
                
                % Extract execution time (minutes) using regex
                % Matches digits before "[mins]"
                timeToken = regexp(str, '([\d\.]+)\s*\[mins\]', 'tokens');
                if ~isempty(timeToken)
                    runTimes(r) = str2double(timeToken{1}{1});
                end
                
                % Check success status
                if contains(str, '[Success]')
                    runSuccess(r) = true;
                end
            end
            
            % Count how many runs succeeded out of 3
            numSuccessRuns = sum(runSuccess);
            switch numSuccessRuns
                case 0
                    puzzlesSucceeded0 = puzzlesSucceeded0 + 1;
                case 1
                    puzzlesSucceeded1 = puzzlesSucceeded1 + 1;
                case 2
                    puzzlesSucceeded2 = puzzlesSucceeded2 + 1;
                case 3
                    puzzlesSucceeded3 = puzzlesSucceeded3 + 1;
            end
            
            % Calculate average runtime over the 3 seeds for this puzzle
            avgRuntimes(p) = mean(runTimes);
        end
        
        success0(s) = puzzlesSucceeded0;
        success1(s) = puzzlesSucceeded1;
        success2(s) = puzzlesSucceeded2;
        success3(s) = puzzlesSucceeded3;
        
        % Runtime binning based on average runtime (cast as integers using round/fix)
        binnedCounts(s, 1) = round(sum(avgRuntimes < 5));
        binnedCounts(s, 2) = round(sum(avgRuntimes >= 5 & avgRuntimes < 10));
        binnedCounts(s, 3) = round(sum(avgRuntimes >= 10 & avgRuntimes < 15));
        binnedCounts(s, 4) = round(sum(avgRuntimes >= 15 & avgRuntimes < 30));
        binnedCounts(s, 5) = round(sum(avgRuntimes >= 30));
    end
    
    % Display final summary table with integer formatting for binned counts and string formatting for success counts
    SummaryTable = table(solvers', ...
        string(success0) + " / " + string(numPuzzles), ...
        string(success1) + " / " + string(numPuzzles), ...
        string(success2) + " / " + string(numPuzzles), ...
        string(success3) + " / " + string(numPuzzles), ...
        int32(binnedCounts(:,1)), int32(binnedCounts(:,2)), int32(binnedCounts(:,3)), int32(binnedCounts(:,4)), int32(binnedCounts(:,5)), ...
        'VariableNames', {'Solver', 'Success_0_Runs', 'Success_Only_1_Runs', 'Success_Only_2_Runs', 'Success_All_3_Runs', 'LessThan_5min', 'Between_5_10min', 'Between_10_15min', 'Between_15_30min', 'GreaterThan_30min'});
    
    disp('--- Summary Table Results ---');
    disp(SummaryTable);
end

function saveTableToFiles(resultsTable, txt_file_path, math_file_path)
    saveTableToTextFile(resultsTable, txt_file_path);
    saveTableToMatFile(resultsTable, math_file_path);
end

function saveTableToTextFile(resultsTable, txt_file_path)
    rawString = evalc('disp(resultsTable)');
    cleanString = regexprep(rawString, '<[^>]*>', '');
    fileID = fopen(txt_file_path, 'w');
    if fileID == -1
        error('Could not open file for writing.');
    end
    fprintf(fileID, '%s', cleanString);
    fclose(fileID);
end

function saveTableToMatFile(resultsTable, math_file_path)
    save(math_file_path, 'resultsTable');
end