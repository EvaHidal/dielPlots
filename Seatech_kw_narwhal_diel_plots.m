%%% Diel plot of Oo (killer whale, from xlsx event log) and
%%% Mm (narwhal, from zID .mat) presence.


clearvars; close all; clc;

%% Inputs
xlsxFile = 'E:\CANARC_ALL_Final_ID\MI\MI_05_MEHS_Data.xlsx';
matFile  = 'E:\CANARC_ALL_Final_ID\MI\CANARC_MI_All_ID2.mat';
siteName = 'MI';

% MI Deployment coord:
Lat  = 72.05;
Long = -80.50;

useLocalTime = true;
UTC_offset   = -5/24;

gapThreshold = 15/(60*24); % 15 min to define event
mmLabel      = 2;          % species label #  for Mm

% Plot start and end

% customPlotStart = [];                    % auto
customPlotStart = datenum('07/25/2024');   % manual start
% customPlotEnd = [];                      % auto
customPlotEnd   = datenum('10/15/2024');   % manual end


% Handle polar day / midnight sun at high latitudes
minNightMin = 10;

saveDir = 'E:\CANARC_ALL_Final_ID\Oo_Mm_diel_plot';
if ~exist(saveDir,'dir'), mkdir(saveDir); end

addpath('G:\backup\NUNAT\code_102925\dial_plots\NUNAT_version');

%% Load killer whales from MEHS data
T    = readtable(xlsxFile);
T_oo = T(strcmp(T.SpeciesCode, 'Oo'), :);

ooStart = datenum(T_oo.StartTime);
ooEnd   = datenum(T_oo.EndTime);

fprintf('Loaded %d Oo events from xlsx\n', numel(ooStart));

%% Load ID from Mm

load(matFile, 'zID');

% filter for narwhal clicks
mmClicks = sort(zID(zID(:,2) == mmLabel, 1));

% trim to time range
tMin = floor(min(ooStart)) - 10;
tMax = ceil(max(ooEnd))    + 10;
mmClicks = mmClicks(mmClicks >= tMin & mmClicks <= tMax);

% split into events at gaps > gapThreshold
gaps     = diff(mmClicks);
breakIdx = find(gaps > gapThreshold);

starts = [1; breakIdx+1];
ends   = [breakIdx; numel(mmClicks)];
eventBounds = zeros(numel(starts), 2);
for i = 1:numel(starts)
    eventBounds(i,:) = [mmClicks(starts(i)), mmClicks(ends(i))];
end

mmStart = eventBounds(:,1);
mmEnd   = eventBounds(:,2);

fprintf('Found %d Mm narwhal events from %d clicks\n', size(eventBounds,1), numel(mmClicks));

%% Set local time
if useLocalTime
    timeOffset = UTC_offset;
    timeLabel  = sprintf('Local time (UTC%+.1f)', UTC_offset*24);
else
    timeOffset = 0;
    timeLabel  = 'UTC time';
end

% date range
padDays = 3;
allStarts = [ooStart; mmStart];
allEnds   = [ooEnd;   mmEnd];

if ~isempty(customPlotStart)
    dayOne = customPlotStart;
else
    dayOne = floor(min(allStarts)) - padDays;
end
if ~isempty(customPlotEnd)
    dayEnd = customPlotEnd;
else
    dayEnd = ceil(max(allEnds)) + padDays;
end

% 5-min bin vector
binWidth    = 1/(24*12);
vec         = dayOne:binWidth:dayEnd;
vec_shifted = vec + timeOffset;

% shift events
ooStart_s = ooStart + timeOffset;
ooEnd_s   = ooEnd   + timeOffset;
mmStart_s = mmStart + timeOffset;
mmEnd_s   = mmEnd   + timeOffset;

%% Define as presence in 5-min bins
% Oo
ooBin = false(size(vec_shifted));
for e = 1:numel(ooStart_s)
    ooBin = ooBin | (vec_shifted >= ooStart_s(e) - binWidth & vec_shifted <= ooEnd_s(e));
end
ooPres = sort(vec_shifted(ooBin))';

% Mm
mmBin = false(size(vec_shifted));
for e = 1:numel(mmStart_s)
    mmBin = mmBin | (vec_shifted >= mmStart_s(e) - binWidth & vec_shifted <= mmEnd_s(e));
end
mmPres = sort(vec_shifted(mmBin))';

%% Night shading
plotStart = dayOne + timeOffset;
plotEnd   = dayEnd + timeOffset;

dayList = floor(plotStart):floor(plotEnd);
sRise_num = nan(numel(dayList),1);
sSet_num  = nan(numel(dayList),1);
for i = 1:numel(dayList)
    [sR, sS] = sunrise(Lat, Long, 0, UTC_offset*24, datestr(dayList(i),'mm/dd/yyyy'));
    sRise_num(i) = datenum(sR);
    sSet_num(i)  = datenum(sS);
end

nDays       = numel(sSet_num) - 1;
nightPieces = nan(nDays*2 + 1, 2);
k = 1;

minNight = minNightMin / (60*24);

if plotStart < sRise_num(1) && ~isnan(sRise_num(1))
    nightPieces(k,:) = [plotStart sRise_num(1)];
    k = k + 1;
end

for i = 1:nDays
    % skip days with no real night (polar day) or NaN sunrise/sunset
    if isnan(sSet_num(i)) || isnan(sRise_num(i+1))
        continue
    end
    dayLength = sSet_num(i) - sRise_num(i);
    if dayLength > (1 - minNight)  % sun up nearly 24 h
        continue
    end

    d0 = floor(sSet_num(i));
    nightPieces(k,:) = [sSet_num(i), d0 + 1 - 1e-6];
    k = k + 1;
    d1 = floor(sRise_num(i+1));
    nightPieces(k,:) = [d1, sRise_num(i+1)];
    k = k + 1;
end

nightPieces = nightPieces(nightPieces(:,2) > nightPieces(:,1), :);
nightPieces = sortrows(nightPieces, 1);

%% Plot
figh = figure('Color','w','Position',[100 100 700 900]);

% Nighttime shading
if ~isempty(nightPieces)
    visPresence(nightPieces, ...
        'Color','black','Transparency',0.12,'LineStyle','none', ...
        'Resolution_m',1/60,'DateTickInterval',28, ...
        'DateRange',[plotStart plotEnd]);
end
hold on


if ~isempty(mmPres)
    visPresence(datenum(mmPres), ...
        'Color',[0.85 0.33 0.10], 'Resolution_m',10, ...
        'DateTickInterval',60, 'LineStyle','none', ...
        'Label','Mm', 'DateRange',[plotStart plotEnd]);
end


if ~isempty(ooPres)
    visPresence(datenum(ooPres), ...
        'Color',[0 0.45 0.74], 'Resolution_m',10, ...
        'DateTickInterval',60, 'LineStyle','none', ...
        'Label','Oo', 'DateRange',[plotStart plotEnd]);
end


dvStart = datevec(plotStart);
dvEnd   = datevec(plotEnd);
tickDates = [];
for yr = dvStart(1):dvEnd(1)
    for mo = 1:12
        for dy = [1 15]
            d = datenum(yr, mo, dy);
            if d >= plotStart && d <= plotEnd
                tickDates(end+1) = d; 
            end
        end
    end
end
set(gca, 'YTick', tickDates, 'YTickLabel', datestr(tickDates, 'dd-mmm'));
set(gca,'YDir','reverse');
grid off;
xlabel(['Hour of day (' timeLabel ')']);
ylabel('Date');
set(gca,'TickDir','out','box','off','XAxisLocation','bottom','YAxisLocation','left');
ylim([plotStart plotEnd]);

% year annotation 
text(24, plotStart, ['  ' num2str(dvStart(1))], ...
    'FontSize',11,'FontWeight','bold', ...
    'VerticalAlignment','top','HorizontalAlignment','right');

%% Saveeeeee things
print(figh, fullfile(saveDir, 'DielPresence_Oo_Mm_MI'), '-dpng', '-r600');
print(figh, fullfile(saveDir, 'DielPresence_Oo_Mm_MI'), '-dsvg');
close(figh);
fprintf('Saved diel presence plot for Oo + Mm at %s\n', siteName);

%% Legend
legendFig = figure('Color','w','Position',[200 200 200 80]);
ax = axes('Parent',legendFig);
hold(ax,'on')

labels = {'Mm','Oo'};
colors = [0.85 0.33 0.10; 0 0.45 0.74];

for i = 1:numel(labels)
    patch(ax, [0 1 1 0]+0.2, [i-0.7 i-0.7 i-0.3 i-0.3], ...
        colors(i,:), 'EdgeColor','none');
    text(1.5, i-0.5, labels{i}, 'FontSize',12, 'FontWeight','bold', ...
        'VerticalAlignment','middle','FontName','Helvetica');
end

ylim([0 numel(labels)+0.2]);
xlim([0 3]);
axis off

print(legendFig, fullfile(saveDir, 'Legend_Oo_Mm_MI'), '-dpng', '-r600');
print(legendFig, fullfile(saveDir, 'Legend_Oo_Mm_MI'), '-dsvg');
close(legendFig);