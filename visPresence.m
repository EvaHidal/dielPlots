function [BarH, presence_d, presence_dayfrac] = visPresence(presence, varargin)
% [BarH, presence_d, presence_dayfrac] = visPresence(presence, Optional args...)
% Show presence/absence plot
%
% Compatible with MATLAB 2021 and one-column (start-only) detections.
%
% Presence: Nx1 (start times) or Nx2 (start & end times) as MATLAB datenums.
% Optional name/value pairs:
%   'Color', 'DateRange', 'Resolution_m', 'Transparency', 'LineStyle', etc.

% ---- Default parameters ----
Effort = [];
DateRange = [];
Resolution_m = 5;
ResolutionNoEffort_m = 1/60;
Title = [];
DateTickInterval = 7;
HourTickInterval = 3;
BarHeight = 1;
BarOffset = 0;
Color = 'b';
BarH = zeros(2,1);
debug = false;
LineStyle = 'none';
Transparency = 1;
UTCOffset = 0;
XLength_d = 1;
Label = [];
LabeledData = {};
NoEffortColor = [];
Counts = [];

if ~isempty(presence)
    if ~issorted(presence(:,1))
        error('Dates not sorted');
    end
end

% ---- Parse optional arguments ----
vidx = 1;
while vidx < length(varargin)
    switch varargin{vidx}
        case 'Counts'
            Counts = varargin{vidx+1}; vidx=vidx+2;
        case 'UTCOffset'
            UTCOffset = varargin{vidx+1}; vidx=vidx+2;
        case 'DateTickInterval'
            DateTickInterval = varargin{vidx+1}; vidx=vidx+2;
        case 'DateRange'
            DateRange = varargin{vidx+1}; vidx=vidx+2;
        case 'Effort'
            Effort = varargin{vidx+1}; vidx=vidx+2;
        case 'HourTickInterval'
            HourTickInterval = varargin{vidx+1}; vidx=vidx+2;
        case 'Label'
            Label = varargin{vidx+1}; vidx=vidx+2;
        case 'LabeledData'
            LabeledData = varargin{vidx+1}; vidx=vidx+2;
        case 'Resolution_m'
            Resolution_m = varargin{vidx+1}; vidx=vidx+2;
        case 'Title'
            Title = varargin{vidx+1}; vidx=vidx+2;
        case 'BarHeight'
            BarHeight = varargin{vidx+1}; vidx=vidx+2;
        case 'BarOffset'
            BarOffset = varargin{vidx+1}; vidx=vidx+2;
        case 'Color'
            Color = varargin{vidx+1}; vidx=vidx+2;
        case 'NoEffortColor'
            NoEffortColor = varargin{vidx+1}; vidx=vidx+2;
        case 'Debug'
            debug = varargin{vidx+1}; vidx=vidx+2;
        case 'LineStyle'
            LineStyle = varargin{vidx+1}; vidx=vidx+2;
        case 'Transparency'
            Transparency = varargin{vidx+1}; vidx=vidx+2;
        case 'XLength_d'
            XLength_d = varargin{vidx+1}; vidx=vidx+2;
        otherwise
            error('Bad argument %s', varargin{vidx+1});
    end
end

% ---- UTC Offset ----
if UTCOffset ~= 0
    offset = datenum(0,0,0,UTCOffset,0,0);
    presence = presence + offset;
    if ~isempty(Effort), Effort = Effort + offset; end
    if ~isempty(DateRange), DateRange = DateRange + offset; end
    Xstring = sprintf('h (UTC%+.1f)', UTCOffset);
else
    Xstring = 'h (UTC)';
end

% ---- Colors and transparency ----
Color = visRGB(Color);
if isempty(NoEffortColor)
    NoEffortColor = Color;
    NoEffortTransparency = Transparency * 0.10;
else
    NoEffortColor = visRGB(NoEffortColor);
    NoEffortTransparency = 1;
end

% ---- Check dimensions ----
if BarHeight > 1 || BarHeight < 0 || BarHeight + BarOffset > 1
    error('BarHeight must be in [0, 1] and BarHeight + BarOffset <= 1')
end

[rows, cols] = size(presence);
if cols > 2
    error('Bad presence information, must be Nx1 or Nx2');
end

% ---- Determine date range ----
if ~isempty(presence)
    if cols == 1
        dates = [min(presence(:,1)), max(presence(:,1))];
    else
        dates = [min(presence(:,1)), max(presence(:,2))];
    end
else
    dates = [];
end

% ---- Convert presence to offsets ----
if ~isempty(presence)
    [presence_d, presence_dayfrac] = dbDateToOffsets(presence, Resolution_m, debug);

    % ✅ fix: if only start times (1 column), add short end times
    if size(presence_dayfrac,2)==1
        presence_dayfrac(:,2) = presence_dayfrac(:,1) + (Resolution_m/1440);
    end
else
    presence_d = [];
    presence_dayfrac = [];
end

axH = gca;
if exist('brewermap','file')
    cmap = colormap(axH, brewermap([],'YlGnBu'));
else
    cmap = colormap(axH, parula);
end

% ---- Plot detections ----
if ~isempty(presence)
    N = size(presence_d,1);
    if N > 0
        BarH(1) = hggroup('Parent',axH);
        width = diff(presence_dayfrac,1,2);
        for idx = 1:N
            x = presence_dayfrac(idx,1);
            y = presence_d(idx,1)+BarOffset;
            patch([x; x+width(idx); x+width(idx); x], ...
                [y; y; y+BarHeight; y+BarHeight], Color, ...
                'Parent', BarH(1), 'LineStyle', LineStyle, ...
                'FaceAlpha', Transparency, 'EdgeColor', Color);
        end
    end
end

% ---- No effort shading ----
if ~isempty(Effort)
    Effort = dbRemoveOverlap(Effort);
    startP = Effort(1,1) > dates(1);
    stopP = Effort(end,2) < dates(2);
    NoEffort = zeros(size(Effort,1) + startP + stopP - 1, 2);
    if startP, NoEffort(1,:) = [dates(1), Effort(1,1)]; end
    if size(NoEffort,1) > startP + stopP
        NoEffort(startP+1:end-stopP,:) = ...
            [Effort(1:end-1,2) Effort(2:end,1)];
    end
    if stopP, NoEffort(end,:) = [Effort(end,2) dates(2)+1-eps]; end

    [noeffort_d,noeffort_m] = dbDateToOffsets(NoEffort,ResolutionNoEffort_m,debug);
    if size(noeffort_m,2)==1
        noeffort_m(:,2) = noeffort_m(:,1)+(ResolutionNoEffort_m/1440);
    end
    width = diff(noeffort_m,[],2);

    if ~isempty(noeffort_d)
        BarH(2) = hggroup('Parent',axH);
        for idx=1:size(noeffort_d,1)
            x = noeffort_m(idx,1);
            y = noeffort_d(idx,1)+BarOffset;
            % --- invert horizontal axis so night/day appear correctly ---
x = 1 - x;                       % flip 0↔1
patch([x-width(idx); x; x; x-width(idx)], ...
    [y; y; y+BarHeight; y+BarHeight], Color, ...
    'Parent', BarH(1), 'LineStyle', LineStyle, ...
    'FaceAlpha', Transparency, 'EdgeColor', Color);

%             patch([x; x+width(idx); x+width(idx); x], ...
%                 [y; y; y+BarHeight; y+BarHeight], NoEffortColor, ...
%                 'Parent', BarH(2), 'LineStyle','none', ...
%                 'FaceAlpha', NoEffortTransparency);
        end
    end
end

% ---- Axes setup ----
XTicks = linspace(0,1,round(24/HourTickInterval)+1);
set(axH,'XLim',[0,1],'XTick',XTicks,'TickDir','out', ...
    'XTickLabel',XTicks*24,'XGrid','on');

datesTempVec = dates(1):1:dates(end);

if isdatetime(datesTempVec)
    dn = datenum(datesTempVec);
else
    dn = datesTempVec;
end
[Y,M] = datevec(dn);
monthStarts = unique(datenum([Y(:),M(:),ones(numel(Y),1)]));

if max(dates)-min(dates)<700
    datesTick = monthStarts;
else
    step = max(1, floor(numel(monthStarts)/6));
    datesTick = monthStarts(1:step:end);
end

set(axH,'YGrid','on','YTick',datesTick);
datetick(axH,'y','mm/yy','keeplimits','keepticks');
title(Title);
xlabel(Xstring);
end
