# Introduction to EMAdownload

## Introduction

This vignette serves as an introduction the generalized structure of
Ecosystem Monitoring and Assessment (EMA) data sets. The goal of this
package is to allow users an easy way to filter and query EMA’s data
sets in a reproducible way with access to the most up-to-date versions
of the data sets.

One of the difficulties of utilization of EMA’s data sets is that there
is a lot of nuance and institutional knowledge required to curate a
usable data set for a users individual purpose. Survey designs are
catered to given ecosystem monitoring goals and thus survey sampling
designs can vary markedly across the time series. This vignette will
provide a brief overview of the most important nuances that users should
be aware of when working with these data sets. There will be individual
vignettes for each function that outline them in more thorough detail.

------------------------------------------------------------------------

### Data Structure Overview

EMA’s database utilizes a hierarchical structure, with parent records
being each individual sampling event, and child records being data
values collected from those sampling events. The event table utilizes a
primary key composed of three fields: **station_id, event_code, and
gear**. In all cases, when joining child data records with parent event
records, the join should be done on those three fields (station_id,
event_code, and gear). When dealing with catch and fish data
specifically, catch records have parent event records, while individual
fish records (length/weight) have parent catch records. **You can link
fish records directly to their event records, but for data validation,
the parent/child relationship is established with the catch table (thus
ensuring you do not have fish records at a station where you do not have
a catch record for that fish).**

The database itself has a wealth of look-up tables for codes that are
stored within the data tables utilized in this package. Many of these
codes should be intuitive to the user. The Taxonomic Serial Number (tsn)
lookup table is directly provided in the package within the EMA look-up
tables vignette. This table is required because species identifications
are stored as a numerical key, so to add common name and scientific name
to your data files, this is included. Please note that the fish tsn
look-up table is separate from the zooplankton species tsn look-up and
zooplankton stage code look-up.

------------------------------------------------------------------------

#### Event/Event Parameters Table Overviews

The event and event parameter tables are two tables that contain event
sampling information collected during sampling or calculated after
sampling has occurred. Each table uses a primary key of **station_id,
event_code, and gear**. That means each sampling event at each station
ID with each gear has a single record (However, multiple gears can be
deployed simultaneously e.g., Bongo & CAT).

Review the below argument considerations to correctly curate your
dataset.

##### Gear and tow_type

For trawl derived data: gear and tow_type fields indicate what type of
gear/net was used and how it was used (tow_type). Catch values across
tow types differ in area of water column sampled and in how the trawl is
fished (e.g., a surface trawl (tow_type: S) samples a different habitat
than an oblique tow (tow_type: O)). Gear types also differ(see
gear_description) in particular in catch efficiency (i.e. mesh
diameters, cod-end mesh diameters) making them difficult to compare.
Best practice is to start as wide as possible including as many trawl
methods and gears to capture your area of interest, and then pairing
that data set down appropriately to follow the rules outlined above.

Deployment of trawl gear types has varied across space and time. Please
review frequency of gear and tow type.

The most commonly deployed gear/tow type are CAN trawls used as surface
trawl. However, users should consult the tow_type look-up table, as well
as the gear look-up tables, to ensure they are querying all of the tows
that meet their criteria for analysis.

##### Gear Performance

Field values are S (satisfactory), G (good), and Q (questionable). Very
few events are “questionable”, but there should be notes in the
event_notes fields indicating why the event was questionable. Depending
on your use, these events may or may not be usable. Most often it
indicates that something part of the gear did not operate perfectly
during fishing, however it was deemed insignificant enough to remove the
tow. U (unsatisfactory) and A (aborted) tows are removed in the
`join_*()` functions so users should not receive events that were U or
A.

##### Haul Dates and Times

Dates and times are in GMT.

##### Latitude/Longitude descriptors

Several latitude and longitude fields are included in the event table.
The definition of each is dependent on the gear type conducted. See
below:

###### Surface and Midwater Trawls

EQ/Haulback Latitude/Longitude: EQ Lat/long is the point where the net
is fully deployed and considered “fishing”.

Haulback Lat/Long: is the point where the trawl is considered completed
and haulback of the net begins.

Effort/duration/distance calculated between EQ & Haulback.

Optional fields: Gear In/Gear Out Latitude/Longitude where the gear
first enters or exists the water, respectively.

###### Oblique Trawls

Gear In/Gear Out Latitude/Longitude: The lat/long where the gear first
enters or exists the water, respectively.

Effort/duration/distance for oblique tows is calculated between Gear In
& Gear Out.

Optional fields: EQ/haulback Latitude/Longitude. EQ Lat/Long is the
point where the net reaches the lowest point of the oblique tow.
Haulback Lat/Long is the point where retrieval of the net from the
lowest point begins. Practically these are recorded at the same time

##### Effort/Effort Units

Effort calculations differ by tow type, with surface and midwater trawls
using an area swept in square kilometers, while oblique tows use a
volume filtered in cubic kilometers.

**The calculation for effort for surface trawls** is the average
horizontal net opening converted to km multiplied by the haversine
distance (greater circle distance) between EQ lat/long and Haulback
lat/long (km). Units = km^2

**The calculation for effort for oblique trawls** is a calculation of
the average net opening converted to km^2 as estimated by maximum trawl
wire out (mwo_m) multiplied by the haversine distance of the tow between
Gear In lat/long and Gear Out lat/long (km). Units = km^3

##### NBS Strata/BSIERP Region/Oceanographic Domain/Region

Fields that group stations for ease of analysis. NBS Strata groups
stations sampled in the NBS by geographic area. Some strata are excluded
from certain analysis due to infrequent sampling (i.e., NBS cruise
reports). Oceanographic domain filters stations based on bathymetry and
is primarily used for stations in the southern Bering sea. BSIERP
regions are a group of 16 marine regions of the Bering sea originally
established by the Bering Sea Integrated Research Program data available
from Ortiz et al., 2012 and described in Harvey & Sigler 2013.

Region classifies each station into a general region were sampling
occurred based on these latitude classification. **Southeastern Bering
sea (SEBS) is any station south of 59.9N**. **Northern Bering Sea (NBS)
is any station between 59.9N and 65.5N**, and **Arctic is any station
north of 65.5N**. Gulf of Alaska (GOA) stations are classified only as
GOA. Note that it’s common to have a single survey cross a region.

Harvey, H.R. and Sigler, M.F., 2013. An introduction to the Bering Sea
Project: volume II. Deep Sea Research Part II: Topical Studies in
Oceanography, 94, pp.2-6.

Ortiz, I. and Weise, F.G., A. 2012. Marine Regions Boundary Data for the
Bering Sea Shelf and Slope. UCAR/NCAR-EOL/Computing, Data, and Software
Facility. 10.5065/D6DF6P6C.

#### Catch Table Overview

Catch table primary keys: station_id, event_code, gear, species_tsn, and
lhs_code. For each species and life history stage combination at a
single sampling event, there is a single record.

##### Species TSN

Numeric values representing scientific name and common name, see
ITIS\[<https://itis.gov/>\]. These codes are **not always automatically
updated**. However species names in the catch and fish tables are
consistent. It is best practices to use tsn values from
[`get_ema_taxonomy()`](https://afsc-ema.github.io/EMAdownload/reference/get_ema_taxonomy.md)
or species tsn table in the look-up vignette rather than looking up a
species up in ITIS.

##### LHS Codes

Life history stage codes are a somewhat **arbitrary classification based
on historic sorting practices** across the time series for each given
species. LHS codes are better described as length classes rather than
age, since few values have been verified by otolith work.

Generally, for gadids, Age-0 (A0) is anything less than around 100mm
(Pacific cod \< 140 mm). For salmon, juveniles are considered any
specimen under around 300mm. Users who are interested in seeing the
length variation of these should examine the length/weight data for
their species of interest to see how this classification is applied
across the time series.

Previous to 2024, Pollock LHS were age-0, age 1+, but beginning in 2024
field estimations of age-0, age-1, and age 2+ are now being used.
Similar changes have been made to lhs_codes for A0, A1+ versus U for
capelin, sandlance, herring. Please review lhs_codes in catch and fish
tables across the time series.

##### Subsamples

When using the
[`join_event_catch()`](https://afsc-ema.github.io/EMAdownload/reference/join_event_catch.md)
function total_catch_number and total_catch_weight_g fields are the only
catch values returned.

However if users need subsample records they can be obtained by
`get_ema_catch`. If subsample_num/weight are match the total_num/weight
the entire haul was sorted. If they are different the entire catch was
weighed, however only a portion of that catch was sorted, counted, and
re-weighed. The total_catch_number/weight were calculated based on the
subsample counts and weights.

##### 0-Catches

For users who want both poisitive and zero-catch values, use
`join_event_catch(catch0 = TRUE)` function. The
vignettes(join_event_catch_guide, package=“EMAdownload”) has examples of
use. Species tsn needs to be supplied.

#### Fish table overview

The fish table contains all of the length, weight, and special studies
collection information for individuals collected and measured aboard the
survey.

##### Salmon Maturity

At the catch level salmon are designated either I_M (mixed
immature/maturing) or J (juvenile) based on external visual attributes
(length). At the fish table level, if the salmon cavity is opened they
are additionally assigned a J (juvenile), I (immature), or M (maturing)
in the salmon maturity column and provided a sex.

##### Length Type

Length type used to length a fish. Generally length easurement protocols
have not changed for a given species+life history. Except for **in the
early 2010s, when there was a shift from measuring lengths for age-0
gadids from TOTAL LENGTH to STANDARD LENGTH**.

Ben Laurel provided conversions for Walleye pollock and Pacific cod
(below) The conversions for Pollock (Gadus chalcogrammus) in the 30-100
mm range are:

TL(mm) = -0.25145 +1.08123\*SL(mm)

SL(mm) = 0.29353 + 0.92359\*TL(mm)

The conversions for Pacific cod (Gadus macrocephalus) in the 30-100mm
range are

TL(mm) = 0.26250 + 1.0769\*SL(mm)

SL(mm) = 0.06258 + 0.92843\*TL(mm)

##### Special studies fields

Used to flag samples taken for specific studies. Examples include
otolith, scale, stomach, genetics, bomb calorimetry, and isotope
analysis. This column can be used to connect external data sets from lab
processing. Please contact package maintainers or EMA researchers to get
contact information for these data.

##### Catch-Weighting

Not a table available through EMAdownload.

However, specimen level data (fish table) are only the individuals that
were measured ship board and are not numerically representative of the
total number of a species caught at that station. Depending on the
objective of the analysis, it may be best to catch-weight the specimen
data (e.g., lengths or weights).Typically we limit the number of
measured individuals at each station (e.g., only sampling 100 age-0
gadids).

There is a vignette available that details a method for doing this
procedure vignette(catch_weighting,package=“EMAdownload”).

### Ending Notes

The goal of this package was to introduce a simple tool to create easily
reproducible data sets from EMA’s database in an effort to both expand
use of EMAs data sets as well as give regular users a tool for querying
reproducible data sets containing the most up-to-date data while being
able to pull the data directly into R.

Given the high degree of nuance to the data set, there is a lot of
front-loaded information that users really should be aware of when
curating a data set for analysis. The default arguments for our
functions are set up in a way where a user should get a reasonably
functional data set for their species+lhs combinations of interest.
Please reach out to package maintainers if you have any questions about
curating a dataset for a given use.

For any issues, please post them at
<https://github.com/afsc-ema/EMAdownload/issues>.
