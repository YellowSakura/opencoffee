# OpenCoffee

[![License: MIT](https://img.shields.io/badge/License-MIT-blue)](https://opensource.org/licenses/MIT)
[![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)](https://www.python.org)
[![uv](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/astral-sh/uv/main/assets/badge/v0.json)](https://github.com/astral-sh/uv)
[![Linting: pylint](https://img.shields.io/badge/Linting-pylint-yellowgreen)](https://github.com/pylint-dev/pylint)

<img align="left" width="100px" src="docs/coffee-cup.png">

A simple, open-source, localizable, extensible, and [privacy-respecting](#permissions-details) solution (self-hostable with minimal permissions) designed to facilitate connections among colleagues through Slack.  
It takes all the members in a Slack channel and pairs them up for a coffee date.

This solution promotes knowledge sharing, improves communication, and facilitates periodic random introductions, one coffee :coffee: at a time.

While there are various open-source scripts that accomplish similar tasks, the project aims to provide a minimal set of configurations to enhance flexibility.

## Contents

1. [Getting started](#getting-started)
2. [Permissions details](#permissions-details)
3. [Step by step configuration](#step-by-step-configuration)
    - [Slack account](#slack-account)
    - [OpenCoffee configuration](#opencoffee-configuration)
    - [Docker](#docker)
4. [Translation](#translation)
5. [License](#license)

## Getting started

Run the following to install and launch OpenCoffee using [uv](https://github.com/astral-sh/uv):

```console
$ git clone https://github.com/YellowSakura/opencoffee.git
$ cd opencoffee
$ uv sync --extra dev
$ uv run main --help
```

N.B: `uv` is the dependency manager used by the project.  
For more information on how to install it, please refer to the [official documentation](https://github.com/astral-sh/uv).

To use the following commands, you need the `OPENCOFFEE_*` environment variables, usually stored in a `.env` file in the repository root.  
Alternatively, you can use any other file by specifying its name with the `--env FILE` option.

For more details on how to manage the configuration, please refer to the [OpenCoffee configuration](#opencoffee-configuration) section.

To execute an invitation step and send messages to pairs generated from your Slack channel, use the command:

```console
$ uv run main -a invitation
```

On the other hand, with the command:

```console
$ uv run main -a reminder
```

You can perform a reminder step by sending messages to the last pairs generated from the invitation step, reminding them to schedule a coffee date.  
This reminder will not be sent to people who have already communicated with each other in the chat created from OpenCoffee.

The idea is to manage both of the previous commands with cron executions, for example, every Monday for the invitation step, and every Thursday for the reminder step.

---

From a development standpoint, there are other useful commands available through `uv`.

Using the following command, you can execute a full static type checker using [Mypy](https://mypy-lang.org):

```console
$ uv run poe mypy
```

You can perform static code analysis using [Pylint](https://pypi.org/project/pylint/) with the following command:

```console
$ uv run poe pylint
```

For running a complete set of tests using [pytest](https://docs.pytest.org/en), use the following command:

```console
$ uv run poe pytest
```

Finally, to assess the overall quality of OpenCoffee, you can use the following command, which executes all the previous commands:

```console
$ uv run poe quality
```
## Development Setup

After cloning the repository, install all dependencies including development tools:

```console
$ uv sync --extra dev
```

This command will:

- Create a virtual environment automatically
- Install all production dependencies
- Install development dependencies (mypy, pylint, pytest, etc.)
- Lock the dependency versions in `uv.lock`

To update all dependencies to their latest compatible versions:

```console
$ uv lock --upgrade
$ uv sync --extra dev
```

## Permissions details

OpenCoffee aims to make use of a minimal set of Slack permissions for its operation, specifically:

- [channels:read](https://api.slack.com/scopes/channels:read) (optional): This permission is not mandatory, but it enables viewing basic information about public channels in a workspace.  
  It is only required when using the ```max-distance``` algorithm; for more details, please refer to the [OpenCoffee configuration](#opencoffee-configuration) section.
- [chat:write](https://api.slack.com/scopes/chat:write) (mandatory): This permission is required to send messages in a group with people created by the bot.
- [groups:read](https://api.slack.com/scopes/groups:read) (mandatory): This permission is necessary to retrieve basic information about private channels that the bot has been added to, and it is used to access all members in the initial channel.
- [mpim:history](https://api.slack.com/scopes/mpim:history) (mandatory): This permission is used to view messages and other content in group direct messages that the bot has been added to.  
  It is required to empirically check if users in a group created by the bot arrange a coffee date.
- [mpim:write](https://api.slack.com/scopes/mpim:write) (mandatory): This permission allows the bot to start group direct messages with people.  
  It is used in conjunction with ```chat:write``` to create a "dialog bridge" between people.

## Step by step configuration

In this section, we will go through step-by-step instructions on how to set up the integration on Slack and the necessary details to configure OpenCoffee.

### Slack account

The prerequisite is having a pre-configured Slack account with administrator access credentials available.

1. Log in to your Slack administrator account and navigate to the following page: ```https://api.slack.com/apps```
2. Click on "Create an App":

<p align="center" width="100%"><img alt="Step 2" src="docs/slack-setup-guide/step-02.webp"></p>

3. Select "From an app manifest":

<p align="center" width="100%"><img alt="Step 3" src="docs/slack-setup-guide/step-03.webp"></p>

4. Select your workspace and then click "Next":

<p align="center" width="100%"><img alt="Step 4" src="docs/slack-setup-guide/step-04.webp"></p>

5. Replace the YAML code in the corresponding tab with the following one, and then click 'Next':

```yaml
# Schema details can be found at: https://api.slack.com/reference/manifests#metadata
display_information:
  name: OpenCoffee
  long_description: "A simple, open-source, localizable, extensible, and privacy-respecting solution (self-hostable with minimal permissions) designed to facilitate connections among colleagues through Slack.\nIt takes all the members in a channel and pairs them up for a coffee date.\n\nThis solution promotes knowledge sharing, improves communication, and facilitates periodic random introductions, one coffee at a time.\n\nhttps://github.com/YellowSakura/opencoffee"
  description: It takes all the members in a channel and pairs them up for a coffee date
  background_color: "#86523e"
features:
  bot_user:
    display_name: OpenCoffee
    always_online: false
oauth_config:
  scopes:
    bot:
      - channels:read
      - chat:write
      - groups:read
      - mpim:history
      - mpim:write
```
6. Click on "Create":

<p align="center" width="100%"><img alt="Step 6" src="docs/slack-setup-guide/step-06.webp"></p>

7. [**Optional**] Edit the "Display Information," such as changing the description or the icon using the `docs/coffee-cup.png` file, and then click "Save":

<p align="center" width="100%"><img alt="Step 7" src="docs/slack-setup-guide/step-07.webp"></p>

8. Click on "Install to Workspace" in the "Install your app" section and then click on "Allow":

<p align="center" width="100%">
  <img alt="Step 8a" src="docs/slack-setup-guide/step-08a.webp">
  <img alt="Step 8b" src="docs/slack-setup-guide/step-08b.webp">
</p>

9. Go to the "OAuth & Permissions" menu and copy the "Bot User OAuth Token" from the "OAuth Tokens for Your Workspace" section.  
This token will be used for the `OPENCOFFEE_SLACK_API_TOKEN` variable in your OpenCoffee configuration:

<p align="center" width="100%"><img alt="Step 9" src="docs/slack-setup-guide/step-09.webp"></p>

10. Open the Slack application and log in using an admin user account.

11. Create a new public or private channel, such as #coffee (maybe use a little more imagination :wink:), and add a few test users to it.

12. Right-click on the OpenCoffee app and select "View app details":

<p align="center" width="100%"><img alt="Step 12" src="docs/slack-setup-guide/step-12.webp"></p>

13. Copy the "Member ID"; this value will be used for the `OPENCOFFEE_SLACK_IGNORE_USERS` variable in your OpenCoffee configuration:

<p align="center" width="100%"><img alt="Step 13" src="docs/slack-setup-guide/step-13.webp"></p>

14. Click on "Add this app to a channel", then select the channel you previously created and finally click on "Add":

<p align="center" width="100%"><img alt="Step 14" src="docs/slack-setup-guide/step-14.webp"></p>

15. Right-click on your previously created channel and select "View channel details":

<p align="center" width="100%"><img alt="Step 15" src="docs/slack-setup-guide/step-15.webp"></p>

16. Copy the "Channel ID" from the bottom of the "About" section; this value will be used for the `OPENCOFFEE_SLACK_CHANNEL_ID` variable in your OpenCoffee configuration:

<p align="center" width="100%"><img alt="Step 16" src="docs/slack-setup-guide/step-16.webp"></p>

### OpenCoffee configuration

OpenCoffee is configured only through `OPENCOFFEE_*` environment variables.  
Locally, create a `.env` file starting from ```.env.example```:

```console
$ cp .env.example .env
```

On a hosting platform such as Railway, set the same variables in its environment instead (see `docs/Railway.md`).  
Variables already set in the environment always take precedence over the `.env` file.

The various variables are documented in the sample file; the most important are:

* ```OPENCOFFEE_SLACK_API_TOKEN```: Required for communicating with the Slack APIs, this value is obtained in step 9 of the Slack account setup process.
* ```OPENCOFFEE_SLACK_CHANNEL_ID```: Required to identify the channel containing users involved in the OpenCoffee logic, this value is obtained in step 16 of the Slack account setup process.
* ```OPENCOFFEE_SLACK_IGNORE_USERS```: A list of users belonging to the channel to be ignored, e.g. `[U0000000001, U0000000002]`.  
  You must at least include the OpenCoffee users as explained in step 13 of the Slack account setup process.
* ```OPENCOFFEE_GENERATOR_ALGORITHM_TYPE```: Determines the type of algorithm used to generate coffee break pairings.  
  Possible values are: ```simple``` or ```max-distance```.  
  The ```simple``` is the fastest algorithm and generates random combinations, while the ```max-distance``` is slower, but aims to create pairings of individuals who, through heuristics, tend to work less closely together.  
  The default value is ```simple```.  
  ATTENTION: The use of ```max-distance``` requires the ```channels:read``` permission in the Slack app configuration.

Of course, you can have different `.env` files (selected with `--env FILE`) that involve different channels, languages, and any other combination of configurations.

### Docker

The image runs `docker/entrypoint.sh`, which picks the action from the weekday and the hour in the `TZ` timezone (default `Europe/Rome`): invitation on Monday, reminder on Thursday, only at hour `RUN_HOUR` (default `8`).  
To run an action right away, force it with `ACTION`:

```console
$ docker build -t opencoffee .
$ docker run --rm --env-file .env -e ACTION=invitation -v opencoffee-data:/data opencoffee
```

- The `/data` volume keeps the pairs history: without it the reminder finds `No valid file history found!`.
- The entrypoint sets `OPENCOFFEE_HISTORY_PATH` and `OPENCOFFEE_LOG_PATH` under `/data` and logs to stdout only, ignoring the values in `.env`.
- Keep `OPENCOFFEE_TEST_MODE=True` for the first runs, so no message is sent.

For the deploy as a cron job, with all the entrypoint variables (`ACTION`, `RUN_HOUR`, `INVITATION_WEEKDAY`, `REMINDER_WEEKDAY`, `TZ`, `DATA_DIR`), see [docs/Railway.md](docs/Railway.md).

## Translation

OpenCoffee uses a very small set of messages that require translation, so translating it is really simple. Here's what you need to do:

1. Run the following command:

   ```console
   pygettext3 -d messages -o opencoffee/locales/base.pot opencoffee/
   ```

   Make sure you have the `pygettext` package installed on your system.

2. The previous command will generate a file called `base.pot` in the `opencoffee/locales` directory.  
   Now, copy this file to `opencoffee/locales/%ISO CODE%/LC_MESSAGES/messages.po`, where `%ISO CODE%` is your [ISO-639-1](https://en.wikipedia.org/wiki/List_of_ISO_639-1_codes) language code.

3. Translate the `messages.po` file you created earlier by adding translations in the `msgstr` sections.

4. Run the following command in the folder containing your `messages.po` file:

   ```console
   msgfmt messages.po -o messages.mo
   ```

5. Set the `OPENCOFFEE_LANGUAGE` variable in your `.env` file using your `%ISO CODE%`.

## License

The code is licensed under the [MIT License](https://opensource.org/licenses/MIT) by [Yellow Sakura](https://www.yellowsakura.com), [support@yellowsakura.com](mailto:support@yellowsakura.com), see the LICENSE file.

Dependencies:

 * [Mypy](https://mypy-lang.org) is licensed under [MIT License](https://opensource.org/licenses/MIT);
 * [Pylint](https://github.com/pylint-dev/pylint) is licensed under [GPLv2 license](https://github.com/pylint-dev/pylint/blob/main/LICENSE) and [other licenses](https://github.com/pylint-dev/pylint#license);
 * [pytest](https://docs.pytest.org/en) is licensed under [MIT License](https://opensource.org/licenses/MIT);
 * [Python](https://www.python.org) is licensed under [Python Software Foundation License (PSFL)](https://docs.python.org/3/license.html) by Python Software Foundation (PSF);
 * [python-dotenv](https://github.com/theskumar/python-dotenv) is licensed under [BSD-3-Clause License](https://github.com/theskumar/python-dotenv/blob/main/LICENSE);
 * [Python Slack SDK](https://slack.dev/python-slack-sdk) is licensed under [MIT License](https://opensource.org/licenses/MIT) by Slack Technologies, LLC;
 * [SciPy](https://scipy.org) is distributed under a liberal [BSD license](https://github.com/scipy/scipy/blob/main/LICENSE.txt);
 * [tqdm](https://github.com/tqdm/tqdm) is licensed under [MIT License](https://opensource.org/licenses/MIT) and [other licenses](https://github.com/tqdm/tqdm/blob/master/LICENCE);
 * [types-tqdm](https://pypi.org/project/types-tqdm/) is licensed under [Apache-2.0](https://opensource.org/license/apache-2-0).

Images:

 * Mug icons in `docs/coffee-cup.png` created by [Freepik - Flaticon](https://www.flaticon.com/free-icon/coffee-cup_1889938)
