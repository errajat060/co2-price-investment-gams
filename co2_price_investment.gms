$title Which power plants are built when CO2 gets a price?
$ontext
Author : Rajat Kumar
Licence: MIT

QUESTION
  Three regions start with no power plants at all ("greenfield"). Which plants
  should be built, and how does the answer change when CO2 costs money?

METHOD
  Linear program: choose capacity, hourly generation and hourly exchange so
  that the total cost of one day is as low as possible.

HOW TO RUN
  Open this file in GAMS Studio and press F9, or type:  gams co2_price_investment.gms
  No other file is needed. The free GAMS demo licence is large enough.

DATA
  All numbers are round example values chosen for this model. They are not
  measurements and the regions are not real countries.
$offtext

* ------------------------------ 1. Sets --------------------------------------
* A set is a list of names. The model repeats its equations for every name.
Sets
   t        'hours of one day'     / h1*h24 /
   n        'regions'              / North, Centre, South /
   p        'power plant types'    / Nuclear, Lignite, CCGT, OCGT, Wind /
   s        'CO2 price scenarios'  / Zero, Medium, High /
   avail(p,n) 'plant type p may be built in region n'
      / Nuclear.South
        Lignite.Centre
        (CCGT,OCGT).(North,Centre,South)
        Wind.(North,Centre) /;

Alias (n,m);

* --------------------------- 2. Parameters -----------------------------------
* invest     what it costs to own 1 MW of plant for one year [EUR per MW and year]
* fuel       price of the fuel, per unit of heat in the fuel [EUR per MWh thermal]
* eff        share of the heat that becomes electricity      [-]
* carbon     CO2 released per unit of heat in the fuel       [t CO2 per MWh thermal]
Table plant(p,*) 'plant data'
              invest    fuel    eff   carbon
   Nuclear    320000      3    0.35     0
   Lignite    170000      5    0.42     0.40
   CCGT        80000     25    0.58     0.20
   OCGT        45000     25    0.40     0.20
   Wind       120000      0    1.00     0      ;

* Electricity demand in every hour [MW]
Table demand(t,n) 'electricity demand'
         North  Centre  South
   h1      400     700    600
   h2      380     660    570
   h3      370     640    560
   h4      370     640    560
   h5      390     670    580
   h6      430     740    630
   h7      500     860    710
   h8      560     970    790
   h9      590    1030    830
   h10     600    1050    850
   h11     610    1070    860
   h12     620    1080    870
   h13     610    1060    860
   h14     600    1040    850
   h15     590    1020    840
   h16     590    1020    840
   h17     610    1060    870
   h18     650    1130    920
   h19     680    1180    960
   h20     670    1160    950
   h21     630    1080    890
   h22     570     970    810
   h23     500     850    730
   h24     440     760    650 ;

* Share of the wind capacity that can run in every hour, 0 = calm, 1 = full wind [-]
Table wind(t,n) 'wind availability'
         North  Centre
   h1     0.50    0.30
   h2     0.52    0.31
   h3     0.54    0.32
   h4     0.55    0.32
   h5     0.55    0.31
   h6     0.53    0.30
   h7     0.50    0.28
   h8     0.47    0.26
   h9     0.45    0.25
   h10    0.44    0.24
   h11    0.44    0.25
   h12    0.46    0.27
   h13    0.48    0.29
   h14    0.50    0.31
   h15    0.52    0.32
   h16    0.52    0.31
   h17    0.49    0.28
   h18    0.45    0.24
   h19    0.41    0.21
   h20    0.39    0.20
   h21    0.40    0.21
   h22    0.43    0.23
   h23    0.46    0.26
   h24    0.48    0.28 ;

* Largest exchange from the row region to the column region [MW]
Table line(n,m) 'transfer capacity'
            North  Centre  South
   North        0     300      0
   Centre     300       0    250
   South        0     250      0 ;

Parameters
   price(s)   'CO2 price [EUR per t CO2]' / Zero 0, Medium 80, High 160 /
   co2price   'CO2 price of the scenario that is being solved'
   days       'share of one year that the model covers [-]'
   vc(p)      'fuel cost of electricity [EUR per MWh electric]'
   ef(p)      'emissions of electricity [t CO2 per MWh electric]'
   share(p,n,t) 'share of the capacity that can run [-]';

* A plant with 40 % efficiency needs 1/0.40 = 2.5 MWh of fuel for 1 MWh of electricity.
vc(p) = plant(p,'fuel')/plant(p,'eff');
ef(p) = plant(p,'carbon')/plant(p,'eff');

* The investment cost is per year, but the model covers 24 of 8760 hours.
days = card(t)/8760;

* All plants can always run at full capacity, only wind depends on the weather.
share(p,n,t)      = 1;
share('Wind',n,t) = wind(t,n);

* ---------------------------- 3. Variables -----------------------------------
* The solver chooses these values.
Variable COST 'total cost of the day [EUR]';
Positive Variables
   CAP(p,n)     'capacity that is built [MW]'
   GEN(p,n,t)   'generation [MW]'
   FLOW(n,m,t)  'exchange from n to m [MW]';

* ---------------------------- 4. Equations -----------------------------------
Equations
   total          'cost = fuel + CO2 + investment'
   balance(n,t)   'generation + imports - exports = demand'
   limit(p,n,t)   'generation is not above the available capacity';

total..  COST =e= sum((avail(p,n),t), (vc(p) + ef(p)*co2price)*GEN(p,n,t))
                + sum(avail(p,n), days*plant(p,'invest')*CAP(p,n));

balance(n,t)..  sum(p$avail(p,n), GEN(p,n,t))
              + sum(m$line(m,n), FLOW(m,n,t))
              - sum(m$line(n,m), FLOW(n,m,t)) =e= demand(t,n);

limit(p,n,t)$avail(p,n)..  GEN(p,n,t) =l= share(p,n,t)*CAP(p,n);

FLOW.up(n,m,t) = line(n,m);

Model regions / all /;
Option limrow = 0, limcol = 0, solprint = off;

* ------------------- 5. Solve once for every CO2 price -----------------------
Parameters
   r_cap(s,p)     'capacity [MW]'
   r_gen(s,p)     'generation of the day [MWh]'
   r_price(s,n)   'average electricity price, weighted with demand [EUR per MWh]'
   r_sum(s,*)     'cost [EUR] and emissions [t CO2] of the day';

loop(s,
   co2price = price(s);
   solve regions using lp minimizing COST;
   abort$(regions.modelstat <> 1) 'No optimal solution found', s;

   r_cap(s,p) = sum(n$avail(p,n), CAP.l(p,n));
   r_gen(s,p) = sum((n,t)$avail(p,n), GEN.l(p,n,t));
*  The marginal value of the balance is the cost of one more MWh: the price.
   r_price(s,n) = sum(t, balance.m(n,t)*demand(t,n))/sum(t, demand(t,n));
   r_sum(s,'fuel')       = sum(p, vc(p)*r_gen(s,p));
   r_sum(s,'emissions')  = sum(p, ef(p)*r_gen(s,p));
   r_sum(s,'co2')        = co2price*r_sum(s,'emissions');
   r_sum(s,'investment') = sum(p, days*plant(p,'invest')*r_cap(s,p));
   r_sum(s,'total')      = COST.l;
);

* ---------------------------- 6. Self-check ----------------------------------
* The run stops with an error if one of these rules is broken.
abort$(smax(s, abs(r_sum(s,'fuel') + r_sum(s,'co2') + r_sum(s,'investment')
                   - r_sum(s,'total'))) > 0.01) 'Cost parts do not add up', r_sum;
abort$(smax(s, abs(sum(p, r_gen(s,p)) - sum((t,n), demand(t,n)))) > 0.01)
   'Generation is not equal to demand', r_gen;

Option decimals = 1;
display r_cap, r_gen, r_price, r_sum;
execute_unload 'results.gdx', r_cap, r_gen, r_price, r_sum;
