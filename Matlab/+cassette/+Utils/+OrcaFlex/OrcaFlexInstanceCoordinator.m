classdef OrcaFlexInstanceCoordinator < handle
    %ORCAFLEXINSTANCECOORDINATOR undefined
    %   undefined

    properties (GetAccess=protected)
        model
    end

    properties (SetAccess=private)
        inUse (1,1) logical = false
        token (1,1) string = missing
    end

    methods
        function obj = OrcaFlexInstanceCoordinator()
            %initialize empty model
            obj.model = ofxModel();
        end
        function generate_token(obj)
            % Define the character set
            chars = ['A':'Z' 'a':'z' '0':'9'];

            

            % Generate random indices
            strLength = 6;
            idx = randi(numel(chars), 1, strLength);

            % Create the random string
            token = string(chars(idx));

            obj.token=token;
        end

        function [token,model] = acquire(obj)
            if obj.inUse
                error('Cannot acquire orcaflex instance. Currently in use by another model.')
            end
            obj.inUse=true;
            obj.generate_token;
            token=obj.token;
            model=obj.model;
            
            % lease=struct("cleanup",onCleanup(@() obj.release()),"model",obj.model);
        end
        function release(obj,token)
            if obj.token~=token
                warning("trying to release model with different token than checkout token")
            end
            obj.model.Clear()
            obj.inUse=false;
            obj.token=missing;
        end
    end
    
end