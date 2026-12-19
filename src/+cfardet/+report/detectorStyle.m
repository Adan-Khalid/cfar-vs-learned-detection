function [color, marker, name] = detectorStyle(method)
%DETECTORSTYLE Fixed colour, marker and display name per detector (the same in every figure).
switch lower(method)
    case 'ca'
        color = [42 120 214] / 255;
        marker = 'o';
        name = 'CA-CFAR';
    case 'go'
        color = [235 104 52] / 255;
        marker = 's';
        name = 'GO-CFAR';
    case 'so'
        color = [27 175 122] / 255;
        marker = '^';
        name = 'SO-CFAR';
    case 'os'
        color = [237 161 0] / 255;
        marker = 'd';
        name = 'OS-CFAR';
    case 'cnn'
        color = [232 123 164] / 255;
        marker = 'v';
        name = 'CNN';
    case 'cnn2'
        color = [232 123 164] / 255;
        marker = 'x';
        name = 'CNN, smeared targets in training';
    case 'chip'
        color = [0 131 0] / 255;
        marker = 'p';
        name = 'Chip-style CASO';
    otherwise
        color = [82 81 78] / 255;
        marker = '.';
        name = method;
end
end
