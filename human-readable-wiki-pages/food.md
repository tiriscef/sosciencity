#Food

Food keeps your inhabitants alive and in good spirits. What they eat affects their **happiness**, **health** and **sanity**. Every caste has an eating behavior that determines which foods they include in their diet.


##Eating Behaviors

Every caste is either health-conscious, a foodie or a mixed eater. This decides which of the available foods end up in their diet.

###Health-conscious

Health-conscious eaters eat for their health, not for pleasure. They look for the nutrients they are missing, prefer healthy food and like to have a few filling foods. Variety means nothing to them.

<details>
<summary>How health-conscious eaters choose</summary>

- For every nutrition tag they don't have yet, they take the healthiest food that covers it. Foods of their favored taste come first, then neutral ones.
- They eat disliked food only as a last resort, and only to cover an **essential** tag.
- Then they add up to three foods that are healthier than their diet so far.
- Then they add up to two filling foods, the healthiest first, as long as those don't make the diet less healthy.
- If no food brings a nutrition tag, they go into food distress.

</details>

###Foodie

Foodies eat for pleasure. They eat everything they don't dislike, and the more variety, the happier they are. They don't care how healthy their food is - that part is up to you.

<details>
<summary>How foodies choose</summary>

- They eat every available food of their favored and neutral tastes.
- They refuse disliked food. Only when there is nothing else do they eat it, in food distress.

</details>

###Mixed

Mixed eaters love their favored taste, but make sure to get their essential nutrients. They also like appealing and filling food.

<details>
<summary>How mixed eaters choose</summary>

- They eat every available food of their favored taste.
- For every missing **essential** tag they take the most appealing neutral food that covers it. Disliked food only as a last resort.
- Then they add neutral foods that are more appealing than the third best food of their diet so far.
- Then they add up to two filling neutral foods, the most appealing first.
- If they still have fewer foods than their minimum food count, they add the most appealing remaining neutral foods.

</details>

###Serving sizes

Like us, huwans don't eat the same amount of everything: a big serving of potatoes, a spoonful of honey. Staples like bread, potatoes, meat and hearty dishes are **filling**. Inhabitants eat big servings of them, so filling foods carry a large part of the calorie load and are used up faster than other foods. Sweets and condiments are the opposite: they only get **small servings**, so a little of them goes a long way.


##Taste

Each caste has one taste they **favor** and one they **dislike**. The remaining tastes are neutral filler.

- Each favored-tasting food in the diet gives a happiness bonus. Every further one adds a bit less than the one before.
- Each disliked-tasting food gives a happiness malus.
- Having at least one favored food in the diet gives a flat sanity bonus - a small comfort from eating something you enjoy.
- If the disliked taste becomes the plurality of the diet, that monotony of bad food deals a sanity malus.


##Appeal

Every food has an **appeal** value that reflects how pleasant it is to eat, independent of taste. The three highest-appeal foods in the diet each contribute to a flat happiness bonus. Adding more appealing foods is always safe - appeal never has a negative effect, and it stacks up to three foods.


##Nutrition Tags

Foods can carry one or more **nutrition tags** like *protein-rich*, *fat-rich* or *carb-rich*.

- Every caste has a set of **essential** tags. Each missing essential tag gives a health malus. Later castes need more of them.
- Each covered tag gives its bonus, essential or not.

The basic tags are *protein-rich*, *fat-rich*, *carb-rich*, *vitamin-rich*, *fiber-rich* and *mineral-rich*. They are good for the body. Minerals are mostly calcium for eggshells, so they also make inhabitants lay eggs a bit more often.

Huwans also need a few nutrients that humans don't. No caste counts them as essential, but they come with special perks:

- *Lucidin* keeps the mind clear and gives a sanity bonus. Plants use it as a bitter defense compound, so foods rich in it usually taste awful.
- *Purpurin* is the building block of Purple Blood Cells and gives an extra health bonus.
- *Ovolin* helps the body build eggshells. Inhabitants who get enough of it lay eggs more often.

When building a diet, the eating behavior tries to cover all essential tags before adding purely variety-boosting foods. A single food can cover multiple tags if it carries them.


##Variety

Each caste has a **minimum food count** - the number of different foods they expect in their diet.

- Going below the minimum causes a happiness malus per missing food.
- Going above the minimum gives a small happiness bonus per extra food - every further one a bit less than the one before. Health-conscious castes don't care for variety and get no bonus.
- The malus scales linearly: a shortfall of two foods costs twice as much as a shortfall of one.


##Food Distress

When no food matches the caste's normal eating behavior but some food is available, the inhabitants enter **food distress**. They fall back to whatever is on hand:

- *Health-conscious* and *mixed eaters* pick the most appealing available foods.
- *Foodies* are stuck eating their disliked foods.

During food distress all taste-based happiness effects are suppressed - there's no point tracking taste when you have no choice. Instead a caste-specific **distress factor** applies a multiplicative penalty to happiness. Castes later in the progression have stricter distress factors and are less forgiving of a poorly stocked pantry.

Food distress is distinct from outright **starvation** (absolutely no food). 


##Starvation

When there is no food at all - not even something to fall back on - inhabitants starve. Starvation skips all diet effects entirely: no appeal bonus, no taste effects, no nutrition tag evaluation. Instead, two flat multipliers kick in:

- A harsh **happiness factor** halves nominal happiness.
- A harsh **health factor** halves nominal health.

The longer it goes on, the more likely inhabitants are to get sick of malnutrition diseases.
