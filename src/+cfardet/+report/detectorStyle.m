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
    case 'ca_doppler'
        color = [0 131 143] / 255;
        marker = 'h';
        name = 'CA-CFAR along Doppler';
    case 'logt'
        color = [121 85 72] / 255;
        marker = 'p';
        name = 'Log-t CFAR';
    case {'cnn', 'cnn_sim', 'cnn_radar'}
        color = [232 123 164] / 255;
        marker = 'v';
        name = 'CNN';
    case {'cnn2', 'cnn_radar_smear'}
        color = [232 123 164] / 255;
        marker = 'x';
        name = 'CNN, smeared targets in training';
    case 'cnn_sim_logcfar'
        color = [150 90 200] / 255;
        marker = '<';
        name = 'CNN, log power over CA background';
    case 'cnn_sim_konly'
        color = [120 120 120] / 255;
        marker = '>';
        name = 'CNN, trained without Weibull';
    case 'cnn_sim_strong'
        color = [173 20 87] / 255;
        marker = '^';
        name = 'CNN, stronger training targets';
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
