function A = cras_matrix(b_FR, p_FR, q_main, inddis, n)
%CRAS_MATRIX Crater (CRAS) resolution matrix, row-normalized.
%   A = cras_matrix(b_FR, p_FR, q_main, inddis, n)
%     b_FR, p_FR : crater shape parameters, q_main : sputtering-rate factor
%     inddis     : depth grid spacing, n : number of grid points
%   p_FR < 1 convex crater, p_FR > 1 concave crater, p_FR == 1 identity.
%
%   Verbatim port of the "CRA卷积" section of the source scripts,
%   including the final row normalization (sum*inddis).

A  = zeros(n);
dz = inddis;
% NOTE: must use colon-generated grid (as the scripts do: tcra = ra2./q_main
% with ra2 = (0:inddis:wide)'), NOT (0:n-1)*inddis -- the two differ in the
% last bit, which flips ceil() at integer boundaries in the e computation.
tcra = (0:inddis:(n-1)*inddis)'/q_main;

g2 = @(r) r.*(b_FR+2).*(1+(p_FR-1).*(r.^b_FR)).*q_main./(1+r)./(b_FR+2.*p_FR);
zf = @(t, r) (b_FR+2).*(1+(p_FR-1).*(r.^b_FR)).*q_main.*t./(b_FR+2.*p_FR);
rf = @(z, t) nthroot(abs(((z.*(b_FR+2.*p_FR))./(b_FR+2)./q_main./t-1)./(p_FR-1)), b_FR);

if p_FR < 1    % convex crater
    for i = 2:n
        % extend part (below the current depth)
        if zf(tcra(i),0) < (n-1)*dz        % crater bottom inside film
            e  = ceil((zf(tcra(i),0)-(i-1)*dz)/dz);
            up = rf((i+e-2)*dz, tcra(i));
            I_change = integral(g2, 0, up);
            A(i, i+e-1) = I_change;
            for h = 1:e-1
                down = up;
                up   = rf((i+e-2-h)*dz, tcra(i));
                I_change = integral(g2, down, up);
                A(i, i+e-1-h) = I_change;
            end
        else                                % crater bottom beyond film thickness
            e = n-i;
            if e > 0
                for L = 1:e
                    up   = rf((i-2+L)*dz, tcra(i));
                    down = rf((i-1+L)*dz, tcra(i));
                    I_change = integral(g2, down, up);
                    A(i, i-1+L) = I_change;
                end
                I_change = integral(g2, 0, down);
                A(i, n) = I_change;
            end
            I_change = integral(g2, 0, rf((n-1)*dz, tcra(i)));
            A(n, n) = I_change;
        end
        % part above (r -> 1)
        k = 1;
        while (i-1-k)*dz > zf(tcra(i),1)
            down = rf((i-k)*dz,   tcra(i));
            up   = rf((i-1-k)*dz, tcra(i));
            I_change = integral(g2, down, up);
            A(i, i-k) = I_change;
            k = k+1;
        end
        down = up;
        I_change = integral(g2, down, 1);
        A(i, i-k) = I_change;
    end
    I_change = integral(g2, 0, 1);
    A(1,1) = I_change;

elseif p_FR > 1   % concave crater
    for i = 2:n
        e  = ceil(((i-1)*dz - zf(tcra(i),0))/dz);
        up = rf((i-e)*dz, tcra(i));
        I_change = integral(g2, 0, up);
        A(i, i-e) = I_change;
        for h = 1:e-1
            down = up;
            up   = rf((i-e+h)*dz, tcra(i));
            I_change = integral(g2, down, up);
            A(i, i-e+h) = I_change;
        end

        k = 1;
        while (i-1+k)*dz < zf(tcra(i),1) && (i-1+k)*dz <= (n-1)*dz
            down = rf((i-2+k)*dz, tcra(i));
            up   = rf((i-1+k)*dz, tcra(i));
            I_change = integral(g2, down, up);
            A(i, i-1+k) = I_change;
            k = k+1;
        end

        down = up;
        I_change = integral(g2, down, 1);
        A(i, i-1+k) = I_change;
    end
    I_change = integral(g2, 0, 1);
    A(1,1) = I_change;

else              % p_FR == 1: no crater effect
    A = diag(ones(n,1));
end

% row normalization (integral of g over x)
for i = 1:n
    zong = sum(A(i,:))*inddis;
    A(i,:) = A(i,:)./zong;
end
end
