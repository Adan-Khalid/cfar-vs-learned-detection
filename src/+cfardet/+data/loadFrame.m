function frame = loadFrame(file)
%LOADFRAME Raw ADC data of one frame: samples x chirp loops x RX x TX, complex single.
S = load(file, 'adcData');
if ~isfield(S, 'adcData')
    error('cfardet:frame', '%s holds no adcData', file);
end
frame = S.adcData;
if ndims(frame) ~= 4
    error('cfardet:frame', '%s: expected a 4-D adcData array, got %s', file, ...
          mat2str(size(frame)));
end
frame = single(frame);
end
