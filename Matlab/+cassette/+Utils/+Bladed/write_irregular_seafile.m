function write_irregular_seafile(filepath,freq,amp,direction,phase,inargs)
arguments (Input)
    filepath (1,:) string
    freq (1,:) double {mustBePositive}
    amp (1,:) double  {mustBePositive} 
    direction (1,:) double 
    phase (1,:) double
    inargs.description (1,1) string = missing
    inargs.seed (1,1) double = 0
end
arrayfun(@(x)cassette.Utils.mustBeDegrees(x),unique(direction))

data=table(freq,amp,direction,phase);

df=mode(diff(freq));

contents=["source: cassette.Utils.write_irregular_seafile Description: "+inargs.description
"identifier: "+string(datetime("now"))
"duration: "+num2str(1/df,"%.1f")
"funit: Hz"
"dunit: rad"
"dconv: naut"
"seed: "+string(inargs.seed)
"amp method: det"
"phase method: rnd"
"dir method: det"
"components:"
arrayfun(@(f,a,d,p)sprintf("%f,%f,%f,%f",f,a,d,p),data.freq,data.amp,data.direction.*pi/180,data.phase)'];

writelines(contents,filepath)


end