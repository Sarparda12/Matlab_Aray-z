
function [SLL]=find_SLL(FF)

[pks]=findpeaks(((FF(:,:))-max((FF(:,:)))));
pks_sorted=sort(pks,'descend');
SLL=pks_sorted(2);
end